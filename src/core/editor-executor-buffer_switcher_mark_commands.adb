with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Availability_Metadata;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Editor.Buffer_Switcher;
with Editor.Buffer_Switcher.Reviews;
with Editor.Buffer_Switcher.Rows;
with Editor.Buffers;
with Editor.Command_Execution;
with Editor.Executor;
with Editor.Executor.Buffer_Close_Prompt_Commands;
with Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.Buffer_Switcher_Shared;
with Editor.Messages;
with Editor.Overlay_Focus;
with Editor.Render_Cache;
with Editor.Localization;

package body Editor.Executor.Buffer_Switcher_Mark_Commands is

   use type Editor.Buffers.Buffer_Id;
   use type Editor.Buffer_Switcher.Reviews.Pending_Marked_Action_Kind;
   use type Editor.Command_Ids.Command_Id;
   use type Editor.Messages.Message_Severity;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   function Selected_Switcher_Buffer
     (S     : Editor.State.State_Type;
      Found : out Boolean) return Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row
      renames Editor.Executor.Buffer_Switcher_Shared.Selected_Switcher_Buffer;

   procedure Normalize_Switcher_Preview_Target
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Normalize_Switcher_Preview_Target;

   procedure Recompute_Buffer_Switcher_After_Selected_Action
     (S              : in out Editor.State.State_Type;
      Preferred_Id   : Editor.Buffers.Buffer_Id;
      Fallback_Index : Natural)
      renames Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher_After_Selected_Action;

   procedure Recompute_Buffer_Switcher_After_Marked_Action
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Recompute_Buffer_Switcher_After_Marked_Action;

   function Marked_Open_Count
     (S : Editor.State.State_Type) return Natural
      renames Editor.Executor.Buffer_Switcher_Shared.Marked_Open_Count;

   procedure Report_No_Selected_Switcher_Buffer
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Buffer_Switcher_Shared.Report_No_Selected_Switcher_Buffer;

   function Active_Buffer_Switcher_Overlay
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return Editor.Overlay_Focus.Is_Active
        (S.Panel.Overlay_Focus, Editor.Overlay_Focus.Buffer_Switcher_Overlay)
        and then Editor.Buffer_Switcher.Is_Open (S.Surface.Buffer_Switcher);
   end Active_Buffer_Switcher_Overlay;

   function Selected_Open_Buffer_Availability
     (S : Editor.State.State_Type) return Editor.Commands.Availability_Metadata.Command_Availability
   is
      Found : Boolean := False;
      Row   : Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row;
   begin
      if not Active_Buffer_Switcher_Overlay (S) then
         return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
      end if;

      Row := Editor.Executor.Buffer_Switcher_Shared.Selected_Switcher_Buffer
        (S, Found);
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

   function Has_Marked_Open_Buffers
     (S : Editor.State.State_Type) return Boolean
   is
   begin
      return Editor.Buffer_Switcher.Has_Marks (S.Surface.Buffer_Switcher)
        and then Editor.Executor.Buffer_Switcher_Shared.Marked_Open_Count (S) > 0;
   end Has_Marked_Open_Buffers;

   function Buffer_Switcher_Mark_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Set
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear =>
            return Selected_Open_Buffer_Availability (S);

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_All
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Close_Marked
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Pin_Marked
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Unpin_Marked
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_Metadata
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group_Assign
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group_Clear
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label_Set
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label_Clear
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Note_Set
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Note_Clear =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Has_Marked_Open_Buffers (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_marked_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Toggle
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Show
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Hide
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Summary =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Confirm =>
            if Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            elsif Editor.Buffer_Switcher.Pending_Marked_Open_Count
              (S.Surface.Buffer_Switcher, Editor.Buffers.Global_Registry_For_UI) = 0
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_pending_marked_buffers_remain_open"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Cancel =>
            if Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
              Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
            then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_pending_marked_action"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Next
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Previous =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_marked_buffers"));
            end if;
            for I in 1 .. Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) loop
               if Editor.Buffer_Switcher.Row_At (S.Surface.Buffer_Switcher, I).Is_Marked
               then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_marked_buffers"));

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Invert_Visible
            | Editor.Command_Ids.Command_Buffer_Switcher_Mark_Visible =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_visible_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_Visible =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_visible_buffers"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Pinned =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            for I in 1 .. Editor.Buffers.Global_Count loop
               if Editor.Buffers.Global_Summary_At (I).Is_Pinned then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_pinned_buffers"));

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            elsif not Editor.Buffers.Global_Has_Buffer_Groups then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_groups"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            for I in 1 .. Editor.Buffers.Global_Count loop
               if Editor.Buffers.Global_Summary_At (I).Has_Label then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_labels"));

         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Noted =>
            if not Active_Buffer_Switcher_Overlay (S) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_active_overlay"));
            end if;
            for I in 1 .. Editor.Buffers.Global_Count loop
               if Editor.Buffers.Global_Summary_At (I).Has_Note then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_noted_buffers"));

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.not_a_buffer_switcher_mark_command"));
      end case;
   end Buffer_Switcher_Mark_Command_Availability;

   function Switcher_Image (Value : Natural) return String is
   begin
      return Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Both);
   end Switcher_Image;

   function Marked_Open_Id_At
     (S     : Editor.State.State_Type;
      Index : Positive) return Editor.Buffers.Buffer_Id
   is
      Seen : Natural := 0;
      Registry : constant Editor.Buffers.Buffer_Registry := Editor.Buffers.Global_Registry_For_UI;
   begin
      for I in 1 .. Editor.Buffers.Count (Registry) loop
         declare
            Id : constant Editor.Buffers.Buffer_Id := Editor.Buffers.Summary_At (Registry, I).Id;
         begin
            if Editor.Buffer_Switcher.Is_Marked (S.Surface.Buffer_Switcher, Id) then
               Seen := Seen + 1;
               if Seen = Index then
                  return Id;
               end if;
            end if;
         end;
      end loop;
      return Editor.Buffers.No_Buffer;
   end Marked_Open_Id_At;

   type Marked_Target_Array is array (Positive range <>) of Editor.Buffers.Buffer_Id;

   procedure Capture_Marked_Open_Targets
     (S        : Editor.State.State_Type;
      Targets  : out Marked_Target_Array;
      Captured : out Natural)
   is
      Count : constant Natural := Marked_Open_Count (S);
   begin
      Captured := 0;
      for I in 1 .. Count loop
         declare
            Id : constant Editor.Buffers.Buffer_Id := Marked_Open_Id_At (S, I);
         begin
            if Id /= Editor.Buffers.No_Buffer then
               Captured := Captured + 1;
               Targets (Captured) := Id;
            end if;
         end;
      end loop;
   end Capture_Marked_Open_Targets;

   procedure Execute_Buffer_Switcher_Mark_Toggle
     (S : in out Editor.State.State_Type)
   is
      Found : Boolean := False;
      Row   : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
        Selected_Switcher_Buffer (S, Found);
   begin
      if not Found or else Row.Id = Editor.Buffers.No_Buffer then
         Report_No_Selected_Switcher_Buffer (S);
         return;
      end if;
      Editor.Buffer_Switcher.Toggle_Mark (S.Surface.Buffer_Switcher, Row.Id);
      if Editor.Buffer_Switcher.Is_Marked (S.Surface.Buffer_Switcher, Row.Id) then
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                              ("ui.tpl.marked_2", "display_label",
                                                               To_String (Row.Display_Label)));
      else
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                              ("ui.tpl.unmarked", "display_label",
                                                               To_String (Row.Display_Label)));
      end if;
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Toggle;

   procedure Execute_Buffer_Switcher_Mark_Set
     (S : in out Editor.State.State_Type)
   is
      Found : Boolean := False;
      Row   : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
        Selected_Switcher_Buffer (S, Found);
   begin
      if not Found or else Row.Id = Editor.Buffers.No_Buffer then
         Report_No_Selected_Switcher_Buffer (S);
         return;
      end if;
      Editor.Buffer_Switcher.Set_Mark (S.Surface.Buffer_Switcher, Row.Id);
      Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                           ("ui.tpl.marked_2", "display_label",
                                                            To_String (Row.Display_Label)));
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Set;

   procedure Execute_Buffer_Switcher_Mark_Clear
     (S : in out Editor.State.State_Type)
   is
      Found : Boolean := False;
      Row   : constant Editor.Buffer_Switcher.Rows.Buffer_Switcher_Row :=
        Selected_Switcher_Buffer (S, Found);
   begin
      if not Found or else Row.Id = Editor.Buffers.No_Buffer then
         Report_No_Selected_Switcher_Buffer (S);
         return;
      end if;
      Editor.Buffer_Switcher.Clear_Mark (S.Surface.Buffer_Switcher, Row.Id);
      Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                           ("ui.tpl.unmarked", "display_label",
                                                            To_String (Row.Display_Label)));
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Clear;

   procedure Execute_Buffer_Switcher_Mark_Clear_All
     (S : in out Editor.State.State_Type)
   is
      Count : constant Natural := Editor.Buffer_Switcher.Marked_Count (S.Surface.Buffer_Switcher);
   begin
      if Count = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
      else
         Editor.Buffer_Switcher.Clear_All_Marks (S.Surface.Buffer_Switcher);
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                              ("ui.tpl.cleared_marks", "count",
                                                               Localization.Number (Count)));
      end if;
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Clear_All;

   procedure Execute_Buffer_Switcher_Mark_Invert_Visible
     (S : in out Editor.State.State_Type)
   is
      Marked   : Natural := 0;
      Unmarked : Natural := 0;
   begin
      if Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_visible_buffers"));
      else
         Editor.Buffer_Switcher.Invert_Visible_Marks (S.Surface.Buffer_Switcher, Marked, Unmarked);
         Editor.Executor.Shared_Services.Report_Success
           (S, Localization.Text
                 ("ui.tpl.marked_visible_buffers_unmarked_visible_buffers",
                  Arguments =>
                    [Localization.Argument_Of ("marked", Localization.Number (Marked)),
                     Localization.Argument_Of ("unmarked", Localization.Number (Unmarked))]));
      end if;
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Invert_Visible;


   procedure Execute_Buffer_Switcher_Mark_Visible
     (S : in out Editor.State.State_Type)
   is
      Count : Natural := 0;
   begin
      if Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_visible_buffers"));
      else
         Editor.Buffer_Switcher.Mark_Visible_Marks (S.Surface.Buffer_Switcher, Count);
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                              ("ui.tpl.marked_visible_buffers", "count",
                                                               Localization.Number (Count)));
      end if;
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Visible;

   procedure Execute_Buffer_Switcher_Mark_Clear_Visible
     (S : in out Editor.State.State_Type)
   is
      Count : Natural := 0;
   begin
      if Editor.Buffer_Switcher.Row_Count (S.Surface.Buffer_Switcher) = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_visible_buffers"));
      else
         Editor.Buffer_Switcher.Clear_Visible_Marks (S.Surface.Buffer_Switcher, Count);
         if Count = 0 then
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_visible_marked_buffers"));
         else
            Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                                 ("ui.tpl.cleared_marks_from_visible_buffers", "count",
                                                                  Localization.Number (Count)));
         end if;
      end if;
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Clear_Visible;

   procedure Execute_Buffer_Switcher_Mark_Review_Show
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Show_Marked_Review (S.Surface.Buffer_Switcher);
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      if Editor.Buffer_Switcher.Marked_Count (S.Surface.Buffer_Switcher) = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
      else
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.marked_review_shown"));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Review_Show;

   procedure Execute_Buffer_Switcher_Mark_Review_Hide
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffer_Switcher.Hide_Marked_Review (S.Surface.Buffer_Switcher);
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.marked_review_hidden"));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Review_Hide;

   procedure Execute_Buffer_Switcher_Mark_Review_Toggle
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Has_Marked_Review (S.Surface.Buffer_Switcher) then
         Execute_Buffer_Switcher_Mark_Review_Hide (S);
      else
         Execute_Buffer_Switcher_Mark_Review_Show (S);
      end if;
   end Execute_Buffer_Switcher_Mark_Review_Toggle;

   procedure Execute_Buffer_Switcher_Mark_Next
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Select_Next_Marked_Buffer (S.Surface.Buffer_Switcher) then
         Normalize_Switcher_Preview_Target (S);
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.selected_next_marked_buffer"));
      else
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Next;

   procedure Execute_Buffer_Switcher_Mark_Previous
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Select_Previous_Marked_Buffer (S.Surface.Buffer_Switcher) then
         Normalize_Switcher_Preview_Target (S);
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.selected_previous_marked_buffer"));
      else
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Previous;

   procedure Execute_Buffer_Switcher_Mark_Summary
     (S : in out Editor.State.State_Type)
   is
      Count : Natural := 0;
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Count := Marked_Open_Count (S);
      if Count = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
      else
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.marked_buffers", "count",
                                                            Localization.Number (Count)));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Buffer_Switcher_Mark_Summary;

   procedure Execute_Buffer_Switcher_Mark_Pinned
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Pinned (S);
   end Execute_Buffer_Switcher_Mark_Pinned;

   procedure Execute_Buffer_Switcher_Mark_Group
     (S    : in out Editor.State.State_Type;
      Name : String)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Group (S, Name);
   end Execute_Buffer_Switcher_Mark_Group;

   procedure Execute_Buffer_Switcher_Mark_Label
     (S     : in out Editor.State.State_Type;
      Label : String)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Label (S, Label);
   end Execute_Buffer_Switcher_Mark_Label;

   procedure Execute_Buffer_Switcher_Mark_Noted
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Noted (S);
   end Execute_Buffer_Switcher_Mark_Noted;

   procedure Execute_Buffer_Switcher_Mark_Pin_Marked
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Pin_Marked (S);
   end Execute_Buffer_Switcher_Mark_Pin_Marked;

   procedure Execute_Buffer_Switcher_Mark_Unpin_Marked
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Unpin_Marked (S);
   end Execute_Buffer_Switcher_Mark_Unpin_Marked;

   procedure Execute_Buffer_Switcher_Mark_Clear_Metadata
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Clear_Metadata (S);
   end Execute_Buffer_Switcher_Mark_Clear_Metadata;

   procedure Execute_Buffer_Switcher_Mark_Group_Assign
     (S    : in out Editor.State.State_Type;
      Name : String)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Group_Assign (S, Name);
   end Execute_Buffer_Switcher_Mark_Group_Assign;

   procedure Execute_Buffer_Switcher_Mark_Group_Clear
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Group_Clear (S);
   end Execute_Buffer_Switcher_Mark_Group_Clear;

   procedure Execute_Buffer_Switcher_Mark_Label_Set
     (S     : in out Editor.State.State_Type;
      Label : String)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Label_Set (S, Label);
   end Execute_Buffer_Switcher_Mark_Label_Set;

   procedure Execute_Buffer_Switcher_Mark_Label_Clear
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Label_Clear (S);
   end Execute_Buffer_Switcher_Mark_Label_Clear;

   procedure Execute_Buffer_Switcher_Mark_Note_Set
     (S    : in out Editor.State.State_Type;
      Note : String)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Note_Set (S, Note);
   end Execute_Buffer_Switcher_Mark_Note_Set;

   procedure Execute_Buffer_Switcher_Mark_Note_Clear
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Buffer_Switcher_Mark_Metadata_Commands
        .Execute_Buffer_Switcher_Mark_Note_Clear (S);
   end Execute_Buffer_Switcher_Mark_Note_Clear;

   procedure Execute_Buffer_Switcher_Mark_Close_Marked
     (S : in out Editor.State.State_Type)
   is
      Count       : Natural := 0;
      Dirty_Count : Natural := 0;
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Editor.Buffer_Switcher.Prepare_Pending_Marked_Close
        (S.Surface.Buffer_Switcher,
         Editor.Buffers.Global_Registry_For_UI,
         Count,
         Dirty_Count);
      if Count = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_marked_buffers"));
         return;
      end if;
      if Dirty_Count = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.confirm_close_marked_buffers", "count",
                                                            Localization.Number (Count)));
      else
         Editor.Executor.Shared_Services.Report_Info
           (S, Localization.Text
                 ("ui.tpl.confirm_close_marked_buffers_dirty_buffer_may_be_b",
                  Arguments =>
                    [Localization.Argument_Of ("count", Localization.Number (Count)),
                     Localization.Argument_Of ("dirty_count", Localization.Number (Dirty_Count))]));
      end if;
   end Execute_Buffer_Switcher_Mark_Close_Marked;

   procedure Execute_Buffer_Switcher_Mark_Cancel
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) =
        Editor.Buffer_Switcher.Reviews.No_Pending_Marked_Action
      then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_pending_marked_action"));
         return;
      end if;
      Editor.Buffer_Switcher.Clear_Pending_Marked_Action (S.Surface.Buffer_Switcher);
      Recompute_Buffer_Switcher_After_Marked_Action (S);
      Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.marked_close_cancelled"));
   end Execute_Buffer_Switcher_Mark_Cancel;

   procedure Execute_Buffer_Switcher_Mark_Confirm
     (S : in out Editor.State.State_Type)
   is
      Target_Count : constant Natural :=
        Editor.Buffer_Switcher.Pending_Marked_Target_Count (S.Surface.Buffer_Switcher);
      Closed_Count    : Natural := 0;
      Kept_Count      : Natural := 0;
      Seen_Open_Count : Natural := 0;
      Fallback        : constant Natural := Editor.Buffer_Switcher.Selected_Row_Index (S.Surface.Buffer_Switcher);
      Preferred       : constant Editor.Buffers.Buffer_Id := Editor.Buffer_Switcher.Preview_Target (S.Surface.Buffer_Switcher);
   begin
      if Editor.Buffer_Switcher.Pending_Marked_Action (S.Surface.Buffer_Switcher) /=
        Editor.Buffer_Switcher.Reviews.Pending_Marked_Close
      then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_pending_marked_action"));
         return;
      end if;

      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);

      for I in 1 .. Target_Count loop
         declare
            Id : constant Editor.Buffers.Buffer_Id :=
              Editor.Buffer_Switcher.Pending_Marked_Target_At (S.Surface.Buffer_Switcher, I);
            Closed  : Boolean := False;
            Summary : Editor.Buffers.Buffer_Summary;
         begin
            if Id /= Editor.Buffers.No_Buffer
              and then Editor.Buffers.Global_Contains (Id)
            then
               Seen_Open_Count := Seen_Open_Count + 1;
               Summary := Editor.Buffers.Global_Summary_For (Id);
               if Summary.Is_Dirty then
                  Editor.Buffers.Global_Set_Blocked_Close_Surfaced (Id);
                  if Summary.Is_Active then
                     S.Buffer_Lifecycle.File_Info.Blocked_Close_Surfaced := True;
                     Editor.Buffers.Sync_Global_Active_From_State (S);
                  end if;
                  Kept_Count := Kept_Count + 1;
               else
                  Editor.Buffers.Global_Close_Buffer (Id, Closed);
                  if Closed then
                     Editor.Buffer_Switcher.Clear_Mark (S.Surface.Buffer_Switcher, Id);
                     Closed_Count := Closed_Count + 1;
                     Editor.Executor.Buffer_Close_Prompt_Commands.Finalize_Cleanup_Buffer_Close
                       (S, Id, Summary.Is_Active);
                  else
                     Kept_Count := Kept_Count + 1;
                  end if;
               end if;
            end if;
         end;
      end loop;

      Editor.Buffer_Switcher.Clear_Pending_Marked_Action (S.Surface.Buffer_Switcher);

      if Seen_Open_Count = 0 then
         Recompute_Buffer_Switcher_After_Selected_Action (S, Preferred, Fallback);
         Editor.Executor.Shared_Services.Report_Info (S,
           Localization.Text ("ui.no_pending_marked_buffers_remain_open"));
         return;
      end if;

      Recompute_Buffer_Switcher_After_Selected_Action (S, Preferred, Fallback);
      if Closed_Count = 0 and then Kept_Count > 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text
                                                           ("ui.tpl.close_blocked_for_dirty_buffers", "kept_count",
                                                            Localization.Number (Kept_Count)));
      elsif Kept_Count = 0 then
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text
                                                              ("ui.tpl.closed_marked_buffers", "closed_count",
                                                               Localization.Number (Closed_Count)));
      else
         Editor.Executor.Shared_Services.Report_Success
           (S, Localization.Text
                 ("ui.tpl.closed_marked_buffers_dirty_buffer_kept",
                  Arguments =>
                    [Localization.Argument_Of ("closed_count", Localization.Number (Closed_Count)),
                     Localization.Argument_Of ("kept_count", Localization.Number (Kept_Count))]));
      end if;
   end Execute_Buffer_Switcher_Mark_Confirm;

   function Execute_Buffer_Switcher_Mark_Command
     (S  : in out Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Command_Execution.Command_Execution_Result
   is
      Before_Messages : constant Natural := Editor.Messages.Count (S.Panel.Messages);

      function Result_After_Command
        (Command : Editor.Command_Ids.Command_Id)
         return Editor.Command_Execution.Command_Execution_Result
      is
         Found : Boolean := False;
         Msg   : Editor.Messages.Editor_Message;
      begin
         if Editor.Messages.Count (S.Panel.Messages) > Before_Messages then
            Msg := Editor.Messages.Active_Message (S.Panel.Messages, Found);
            if Found then
               if Editor.Messages.Severity (Msg) =
                 Editor.Messages.Error_Message
               then
                  return Editor.Command_Execution.Failed (Command);
               elsif Editor.Messages.Severity (Msg) =
                 Editor.Messages.Warning_Message
               then
                  return Editor.Command_Execution.Unavailable (Command);
               end if;
            end if;
         end if;

         return Editor.Command_Execution.Executed (Command);
      end Result_After_Command;
   begin
      case Id is
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Toggle =>
            Execute_Buffer_Switcher_Mark_Toggle (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Set =>
            Execute_Buffer_Switcher_Mark_Set (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear =>
            Execute_Buffer_Switcher_Mark_Clear (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_All =>
            Execute_Buffer_Switcher_Mark_Clear_All (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Invert_Visible =>
            Execute_Buffer_Switcher_Mark_Invert_Visible (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Visible =>
            Execute_Buffer_Switcher_Mark_Visible (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_Visible =>
            Execute_Buffer_Switcher_Mark_Clear_Visible (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Pinned =>
            Execute_Buffer_Switcher_Mark_Pinned (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group =>
            Report_Info (S, Localization.Text ("ui.no_group_name"));
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label =>
            Report_Info (S, Localization.Text ("ui.no_label_text"));
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Noted =>
            Execute_Buffer_Switcher_Mark_Noted (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Close_Marked =>
            Execute_Buffer_Switcher_Mark_Close_Marked (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Pin_Marked =>
            Execute_Buffer_Switcher_Mark_Pin_Marked (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Unpin_Marked =>
            Execute_Buffer_Switcher_Mark_Unpin_Marked (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Clear_Metadata =>
            Execute_Buffer_Switcher_Mark_Clear_Metadata (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group_Assign =>
            Report_Info (S, Localization.Text ("ui.no_group_name"));
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Group_Clear =>
            Execute_Buffer_Switcher_Mark_Group_Clear (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label_Set =>
            Report_Info (S, Localization.Text ("ui.no_label_text"));
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Label_Clear =>
            Execute_Buffer_Switcher_Mark_Label_Clear (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Note_Set =>
            Report_Info (S, Localization.Text ("ui.no_note_text"));
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Note_Clear =>
            Execute_Buffer_Switcher_Mark_Note_Clear (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Toggle =>
            Execute_Buffer_Switcher_Mark_Review_Toggle (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Show =>
            Execute_Buffer_Switcher_Mark_Review_Show (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Review_Hide =>
            Execute_Buffer_Switcher_Mark_Review_Hide (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Next =>
            Execute_Buffer_Switcher_Mark_Next (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Previous =>
            Execute_Buffer_Switcher_Mark_Previous (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Summary =>
            Execute_Buffer_Switcher_Mark_Summary (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Confirm =>
            Execute_Buffer_Switcher_Mark_Confirm (S);
         when Editor.Command_Ids.Command_Buffer_Switcher_Mark_Cancel =>
            Execute_Buffer_Switcher_Mark_Cancel (S);
         when others =>
            return Editor.Command_Execution.No_Op (Id);
      end case;

      Editor.Render_Cache.Invalidate_All;
      return Result_After_Command (Id);
   end Execute_Buffer_Switcher_Mark_Command;

   procedure Execute_Buffer_Switcher_Mark_Kind
     (S    : in out Editor.State.State_Type;
      Kind : Editor.Command_Kinds.Command_Kind;
      Text : String)
   is
   begin
      case Kind is
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Toggle =>
            Execute_Buffer_Switcher_Mark_Toggle (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Set =>
            Execute_Buffer_Switcher_Mark_Set (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Clear =>
            Execute_Buffer_Switcher_Mark_Clear (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Clear_All =>
            Execute_Buffer_Switcher_Mark_Clear_All (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Invert_Visible =>
            Execute_Buffer_Switcher_Mark_Invert_Visible (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Visible =>
            Execute_Buffer_Switcher_Mark_Visible (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Clear_Visible =>
            Execute_Buffer_Switcher_Mark_Clear_Visible (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Pinned =>
            Execute_Buffer_Switcher_Mark_Pinned (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Group =>
            Execute_Buffer_Switcher_Mark_Group (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Label =>
            Execute_Buffer_Switcher_Mark_Label (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Noted =>
            Execute_Buffer_Switcher_Mark_Noted (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Close_Marked =>
            Execute_Buffer_Switcher_Mark_Close_Marked (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Confirm =>
            Execute_Buffer_Switcher_Mark_Confirm (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Cancel =>
            Execute_Buffer_Switcher_Mark_Cancel (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Pin_Marked =>
            Execute_Buffer_Switcher_Mark_Pin_Marked (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Unpin_Marked =>
            Execute_Buffer_Switcher_Mark_Unpin_Marked (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Clear_Metadata =>
            Execute_Buffer_Switcher_Mark_Clear_Metadata (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Group_Assign =>
            Execute_Buffer_Switcher_Mark_Group_Assign (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Group_Clear =>
            Execute_Buffer_Switcher_Mark_Group_Clear (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Label_Set =>
            Execute_Buffer_Switcher_Mark_Label_Set (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Label_Clear =>
            Execute_Buffer_Switcher_Mark_Label_Clear (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Note_Set =>
            Execute_Buffer_Switcher_Mark_Note_Set (S, Text);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Note_Clear =>
            Execute_Buffer_Switcher_Mark_Note_Clear (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Review_Toggle =>
            Execute_Buffer_Switcher_Mark_Review_Toggle (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Review_Show =>
            Execute_Buffer_Switcher_Mark_Review_Show (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Review_Hide =>
            Execute_Buffer_Switcher_Mark_Review_Hide (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Next =>
            Execute_Buffer_Switcher_Mark_Next (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Previous =>
            Execute_Buffer_Switcher_Mark_Previous (S);
         when Editor.Command_Kinds.Buffer_Switcher_Mark_Summary =>
            Execute_Buffer_Switcher_Mark_Summary (S);
         when others =>
            null;
      end case;
   end Execute_Buffer_Switcher_Mark_Kind;

end Editor.Executor.Buffer_Switcher_Mark_Commands;
