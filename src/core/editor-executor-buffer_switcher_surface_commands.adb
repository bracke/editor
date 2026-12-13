with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Availability_Metadata;
with Editor.Buffer_Switcher;
with Editor.Buffer_Switcher.Filters;
with Editor.Buffer_Switcher.Rows;
with Editor.Buffers;
with Editor.Executor.Buffer_Switcher_Shared;
with Editor.Executor.File_Open_Commands;
with Editor.Executor;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Focus_Management;
with Editor.Render_Cache;
with Editor.Overlay_Focus;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Buffer_Switcher_Surface_Commands is

   use type Editor.Buffers.Buffer_Id;
   use type Editor.Command_Ids.Command_Id;
   use type Editor.Command_Kinds.Command_Kind;

   procedure Recompute_Buffer_Switcher
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher;

   procedure Normalize_Switcher_Preview_Target
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target;

   function Active_Buffer_Switcher_Overlay
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return Editor.Overlay_Focus.Is_Active
        (S.Panel.Overlay_Focus, Editor.Overlay_Focus.Buffer_Switcher_Overlay)
        and then Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher);
   end Active_Buffer_Switcher_Overlay;

   function Selected_Row
     (S     : Editor.State.State_Type;
      Found : out Boolean) return Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row
   is
   begin
      return Editor.Executor.Buffer_Switcher_Shared.Selected_Switcher_Buffer
        (S, Found);
   end Selected_Row;

   function Any_Pinned_Buffer return Boolean is
      Registry : constant Editor.Buffers.Buffer_Registry :=
        Editor.Buffers.Global_Registry_For_UI;
   begin
      for I in 1 .. Editor.Buffers.Count (Registry) loop
         if Editor.Buffers.Summary_At (Registry, I).Is_Pinned then
            return True;
         end if;
      end loop;
      return False;
   end Any_Pinned_Buffer;

   function Any_Labelled_Buffer return Boolean is
      Registry : constant Editor.Buffers.Buffer_Registry :=
        Editor.Buffers.Global_Registry_For_UI;
   begin
      for I in 1 .. Editor.Buffers.Count (Registry) loop
         if Editor.Buffers.Summary_At (Registry, I).Has_Label then
            return True;
         end if;
      end loop;
      return False;
   end Any_Labelled_Buffer;

   function Any_Noted_Buffer return Boolean is
      Registry : constant Editor.Buffers.Buffer_Registry :=
        Editor.Buffers.Global_Registry_For_UI;
   begin
      for I in 1 .. Editor.Buffers.Count (Registry) loop
         if Editor.Buffers.Summary_At (Registry, I).Has_Note then
            return True;
         end if;
      end loop;
      return False;
   end Any_Noted_Buffer;

   function Selected_Open_Buffer_Availability
     (S : Editor.State.State_Type) return Editor.Commands.Availability_Metadata.Command_Availability
   is
      Found : Boolean := False;
      Row   : Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row;
   begin
      if not Active_Buffer_Switcher_Overlay (S) then
         return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
      end if;

      Row := Selected_Row (S, Found);
      if not Found then
         return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_selected"));
      elsif Row.Id = Editor.Buffers.No_Buffer then
         return Editor.Commands.Availability_Metadata.Unavailable (
           Localization.Text ("ui.selected_row_is_not_a_buffer"));
      elsif not Editor.Buffers.Global_Contains (Row.Id) then
         return Editor.Commands.Availability_Metadata.Unavailable (
           Localization.Text ("ui.selected_buffer_is_no_longer_open"));
      end if;

      return Editor.Commands.Availability_Metadata.Available;
   end Selected_Open_Buffer_Availability;

   function Buffer_Switcher_Surface_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_Buffer_Switcher =>
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Close_Buffer_Switcher =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Accept_Buffer_Switcher =>
            return Selected_Open_Buffer_Availability (S);

         when Editor.Command_Ids.Command_Buffer_Switcher_Next_Result
            | Editor.Command_Ids.Command_Buffer_Switcher_Previous_Result =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_selected"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Filter_Clear =>
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Filter_Pinned =>
            if not Any_Pinned_Buffer then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_matching_open_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Filter_Group =>
            if not Editor.Buffers.Global_Has_Buffer_Groups then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_groups"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Filter_Label =>
            if not Any_Labelled_Buffer then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_labels"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Filter_Noted =>
            if not Any_Noted_Buffer then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_matching_open_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Sort_Default
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Recent
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Name
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Pinned
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Group
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Label
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Sort_Previous =>
            if Editor.Buffers.Global_Count = 0
              and then not Editor.State.Has_Active_Buffer (S)
            then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_open_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.not_a_buffer_switcher_surface_command"));
      end case;
   end Buffer_Switcher_Surface_Command_Availability;

   procedure Report_Buffer_Switcher_Count
     (S : in out Editor.State.State_Type)
   is
      Count  : constant Natural :=
        Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher);
      Filter : constant String :=
        Editor.Buffer_Switcher.Filter_Text (S.Surface.Buffer_Switcher);
      Metadata_Filter : constant String :=
        Editor.Buffer_Switcher.Metadata_Filter_Description (S.Surface.Buffer_Switcher);
   begin
      if Count = 0 then
         if Metadata_Filter'Length > 0 then
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_matching_open_buffers"));
         elsif Filter'Length = 0 then
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.buffers_0_open"));
         else
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.buffers_no_matches"));
         end if;
      elsif Metadata_Filter'Length > 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.switcher_filter", "metadata_filter",
                                                            Metadata_Filter));
      elsif Filter'Length = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.buffers_open", "count",
                                                            Localization.Number (Count)));
      elsif Count = 1 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.buffers_1_match"));
      else
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.buffers_matches", "count",
                                                            Localization.Number (Count)));
      end if;
   end Report_Buffer_Switcher_Count;

   procedure Execute_Open_Buffer_Switcher
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Clear_Restore_Feedback_Current (S);
      Editor.Executor.Activate_Overlay (S, Editor.Overlay_Focus.Buffer_Switcher_Overlay);
      Recompute_Buffer_Switcher (S);
      Report_Buffer_Switcher_Count (S);
   end Execute_Open_Buffer_Switcher;

   procedure Execute_Close_Buffer_Switcher
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Overlay_Focus.Is_Active
        (S.Panel.Overlay_Focus, Editor.Overlay_Focus.Buffer_Switcher_Overlay)
      then
         Editor.Executor.Dismiss_Active_Overlay
           (S, Editor.Overlay_Focus.Dismiss_Command);
      else
         Editor.Buffer_Switcher.Close (S.Surface.Buffer_Switcher);
         Editor.Render_Cache.Invalidate_All;
      end if;
   end Execute_Close_Buffer_Switcher;

   procedure Execute_Accept_Buffer_Switcher
     (S : in out Editor.State.State_Type)
   is
      Found : Boolean := False;
      Row   : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
        Editor.Buffer_Switcher.Selected_Row (S.Surface.Buffer_Switcher, Found);
   begin
      Editor.Executor.Clear_Restore_Feedback_Current (S);
      if not Found or else Row.Id = Editor.Buffers.No_Buffer then
         Editor.Executor.Shared_Services.Report_Warning (S,
           Localization.Text ("ui.buffer_switcher_no_buffer_selected"));
         Editor.Render_Cache.Invalidate_All;
         return;
      elsif not Editor.Buffers.Global_Contains (Row.Id) then
         Editor.Executor.Shared_Services.Report_Warning (S, Localization.Text ("ui.selected_buffer_is_no_longer_open"));
         Editor.Render_Cache.Invalidate_All;
         return;
      end if;

      if Editor.Overlay_Focus.Is_Active
        (S.Panel.Overlay_Focus, Editor.Overlay_Focus.Buffer_Switcher_Overlay)
      then
         Editor.Executor.Dismiss_Active_Overlay
           (S, Editor.Overlay_Focus.Dismiss_Accept);
      else
         Editor.Buffer_Switcher.Close (S.Surface.Buffer_Switcher);
      end if;
      Editor.Executor.File_Open_Commands.Execute_Switch_Buffer (S, Row.Id, Emit_Feedback => False);
      Editor.Focus_Management.Restore_Focus_To_Editor (S);
      Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.buffer_switched"));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Accept_Buffer_Switcher;

   procedure Execute_Buffer_Switcher_Next_Result
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Move_Selection_Down (S.Surface.Buffer_Switcher);
      Normalize_Switcher_Preview_Target (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Next_Result;

   procedure Execute_Buffer_Switcher_Previous_Result
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Move_Selection_Up (S.Surface.Buffer_Switcher);
      Normalize_Switcher_Preview_Target (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Previous_Result;

   procedure Execute_Buffer_Switcher_Insert_Text
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Editor.Buffer_Switcher.Insert_Text (S.Surface.Buffer_Switcher, Text);
         Recompute_Buffer_Switcher (S);
         Report_Buffer_Switcher_Count (S);
      end if;
   end Execute_Buffer_Switcher_Insert_Text;

   procedure Execute_Buffer_Switcher_Backspace
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Editor.Buffer_Switcher.Backspace (S.Surface.Buffer_Switcher);
         Recompute_Buffer_Switcher (S);
         Report_Buffer_Switcher_Count (S);
      end if;
   end Execute_Buffer_Switcher_Backspace;

   procedure Execute_Buffer_Switcher_Delete_Forward
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Editor.Buffer_Switcher.Delete_Forward (S.Surface.Buffer_Switcher);
         Recompute_Buffer_Switcher (S);
         Report_Buffer_Switcher_Count (S);
      end if;
   end Execute_Buffer_Switcher_Delete_Forward;

   procedure Execute_Buffer_Switcher_Move_Cursor_Left
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Move_Cursor_Left (S.Surface.Buffer_Switcher);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Move_Cursor_Left;

   procedure Execute_Buffer_Switcher_Move_Cursor_Right
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Move_Cursor_Right (S.Surface.Buffer_Switcher);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Move_Cursor_Right;

   procedure Execute_Buffer_Switcher_Filter_Clear
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Clear_Metadata_Filter (S.Surface.Buffer_Switcher);
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Recompute_Buffer_Switcher (S);
      else
         Editor.Render_Cache.Invalidate_All;
      end if;
      Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.switcher_filter_cleared"));
   end Execute_Buffer_Switcher_Filter_Clear;

   procedure Execute_Buffer_Switcher_Filter_Pinned
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Set_Pinned_Filter (S.Surface.Buffer_Switcher);
      if not Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Editor.Executor.Clear_Restore_Feedback_Current (S);
         Editor.Executor.Activate_Overlay (S, Editor.Overlay_Focus.Buffer_Switcher_Overlay);
      end if;
      Recompute_Buffer_Switcher (S);
      Report_Buffer_Switcher_Count (S);
   end Execute_Buffer_Switcher_Filter_Pinned;

   procedure Execute_Buffer_Switcher_Filter_Group
     (S    : in out Editor.State.State_Type;
      Name : String)
   is
      Group : constant String := Editor.Executor.Trimmed_Command_Text (Name);
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      if not Editor.Buffers.Global_Has_Buffer_Groups then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_buffer_groups"));
      elsif Group'Length = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_group_name"));
      else
         Editor.Buffer_Switcher.Set_Group_Filter (S.Surface.Buffer_Switcher, Group);
         if not Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
            Editor.Executor.Clear_Restore_Feedback_Current (S);
            Editor.Executor.Activate_Overlay (S, Editor.Overlay_Focus.Buffer_Switcher_Overlay);
         end if;
         Recompute_Buffer_Switcher (S);
         Report_Buffer_Switcher_Count (S);
      end if;
   end Execute_Buffer_Switcher_Filter_Group;

   procedure Execute_Buffer_Switcher_Filter_Label
     (S     : in out Editor.State.State_Type;
      Label : String)
   is
      Text : constant String := Editor.Executor.Trimmed_Command_Text (Label);

      function Any_Labelled_Buffer return Boolean is
         Registry : constant Editor.Buffers.Buffer_Registry := Editor.Buffers.Global_Registry_For_UI;
      begin
         for I in 1 .. Editor.Buffers.Count (Registry) loop
            if Editor.Buffers.Summary_At (Registry, I).Has_Label then
               return True;
            end if;
         end loop;
         return False;
      end Any_Labelled_Buffer;
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      if not Any_Labelled_Buffer then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_buffer_labels"));
      elsif Text'Length = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_buffer_label"));
      else
         Editor.Buffer_Switcher.Set_Label_Filter (S.Surface.Buffer_Switcher, Text);
         if not Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
            Editor.Executor.Clear_Restore_Feedback_Current (S);
            Editor.Executor.Activate_Overlay (S, Editor.Overlay_Focus.Buffer_Switcher_Overlay);
         end if;
         Recompute_Buffer_Switcher (S);
         Report_Buffer_Switcher_Count (S);
      end if;
   end Execute_Buffer_Switcher_Filter_Label;

   procedure Execute_Buffer_Switcher_Filter_Noted
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Set_Noted_Filter (S.Surface.Buffer_Switcher);
      if not Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Editor.Executor.Clear_Restore_Feedback_Current (S);
         Editor.Executor.Activate_Overlay (S, Editor.Overlay_Focus.Buffer_Switcher_Overlay);
      end if;
      Recompute_Buffer_Switcher (S);
      Report_Buffer_Switcher_Count (S);
   end Execute_Buffer_Switcher_Filter_Noted;

   procedure Report_Buffer_Switcher_Sort
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Shared_Services.Report_Info
        (S, Localization.Text
              ("ui.tpl.switcher_sort", "sort_mode_description",
               Editor.Buffer_Switcher.Sort_Mode_Description (S.Surface.Buffer_Switcher)));
   end Report_Buffer_Switcher_Sort;

   procedure Execute_Buffer_Switcher_Sort
     (S    : in out Editor.State.State_Type;
      Mode : Editor.Buffer_Switcher.Filters.Switcher_Sort_Mode)
   is
   begin
      Editor.Buffer_Switcher.Set_Sort_Mode (S.Surface.Buffer_Switcher, Mode);
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Recompute_Buffer_Switcher (S);
      else
         Editor.Render_Cache.Invalidate_All;
      end if;
      Report_Buffer_Switcher_Sort (S);
   end Execute_Buffer_Switcher_Sort;

   procedure Execute_Buffer_Switcher_Sort_Next
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Next_Sort_Mode (S.Surface.Buffer_Switcher);
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Recompute_Buffer_Switcher (S);
      else
         Editor.Render_Cache.Invalidate_All;
      end if;
      Report_Buffer_Switcher_Sort (S);
   end Execute_Buffer_Switcher_Sort_Next;

   procedure Execute_Buffer_Switcher_Sort_Previous
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Previous_Sort_Mode (S.Surface.Buffer_Switcher);
      if Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher) then
         Recompute_Buffer_Switcher (S);
      else
         Editor.Render_Cache.Invalidate_All;
      end if;
      Report_Buffer_Switcher_Sort (S);
   end Execute_Buffer_Switcher_Sort_Previous;

   procedure Execute_Buffer_Switcher_Surface_Kind
     (S    : in out Editor.State.State_Type;
      Kind : Editor.Command_Kinds.Command_Kind;
      Text : String)
   is
   begin
      case Kind is
         when Editor.Command_Kinds.Open_Buffer_Switcher =>
            Execute_Open_Buffer_Switcher (S);
         when Editor.Command_Kinds.Close_Buffer_Switcher =>
            Execute_Close_Buffer_Switcher (S);
         when Editor.Command_Kinds.Accept_Buffer_Switcher =>
            Execute_Accept_Buffer_Switcher (S);
         when Editor.Command_Kinds.Buffer_Switcher_Next_Result =>
            Execute_Buffer_Switcher_Next_Result (S);
         when Editor.Command_Kinds.Buffer_Switcher_Previous_Result =>
            Execute_Buffer_Switcher_Previous_Result (S);
         when Editor.Command_Kinds.Buffer_Switcher_Insert_Text =>
            Execute_Buffer_Switcher_Insert_Text (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Backspace =>
            Execute_Buffer_Switcher_Backspace (S);
         when Editor.Command_Kinds.Buffer_Switcher_Delete_Forward =>
            Execute_Buffer_Switcher_Delete_Forward (S);
         when Editor.Command_Kinds.Buffer_Switcher_Move_Cursor_Left =>
            Execute_Buffer_Switcher_Move_Cursor_Left (S);
         when Editor.Command_Kinds.Buffer_Switcher_Move_Cursor_Right =>
            Execute_Buffer_Switcher_Move_Cursor_Right (S);
         when Editor.Command_Kinds.Buffer_Switcher_Filter_Clear =>
            Execute_Buffer_Switcher_Filter_Clear (S);
         when Editor.Command_Kinds.Buffer_Switcher_Filter_Pinned =>
            Execute_Buffer_Switcher_Filter_Pinned (S);
         when Editor.Command_Kinds.Buffer_Switcher_Filter_Group =>
            Execute_Buffer_Switcher_Filter_Group (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Filter_Label =>
            Execute_Buffer_Switcher_Filter_Label (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Filter_Noted =>
            Execute_Buffer_Switcher_Filter_Noted (S);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Default =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Default_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Recent =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Recent_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Name =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Name_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Pinned =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Pinned_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Group =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Group_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Label =>
            Execute_Buffer_Switcher_Sort
              (S, Editor.Buffer_Switcher.Filters.Label_Sort);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Next =>
            Execute_Buffer_Switcher_Sort_Next (S);
         when Editor.Command_Kinds.Buffer_Switcher_Sort_Previous =>
            Execute_Buffer_Switcher_Sort_Previous (S);
         when others =>
            null;
      end case;
   end Execute_Buffer_Switcher_Surface_Kind;

end Editor.Executor.Buffer_Switcher_Surface_Commands;
