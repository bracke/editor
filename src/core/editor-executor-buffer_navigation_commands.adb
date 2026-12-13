with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Availability_Metadata;
with Editor.Buffers;
with Editor.Executor;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.File_Open_Commands;
with Editor.Recent_Buffers;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Buffer_Navigation_Commands is

   use Editor.Commands;
   use type Editor.Buffers.Buffer_Id;

   function Buffer_Navigation_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Command_Next_Buffer_Group
            | Command_Previous_Buffer_Group =>
            if not Editor.Buffers.Global_Has_Buffer_Groups then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_buffer_groups"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Command_Next_Buffer | Command_Previous_Buffer =>
            if Editor.Buffers.Global_Count = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_open_buffers"));
            elsif Editor.Buffers.Global_Count = 1 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.only_one_buffer_open"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Command_Previous_Recent_Buffer =>
            if Editor.Buffers.Global_Count < 2 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_previous_buffer"));
            elsif not Editor.Recent_Buffers.Has_Previous
              (S.Navigation.Recent_Buffers,
               Natural (Editor.Buffers.Global_Active_Buffer))
            then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_previous_buffer"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Command_Next_Recent_Buffer =>
            if Editor.Buffers.Global_Count < 2 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_next_buffer"));
            elsif not Editor.Recent_Buffers.Has_Next (S.Navigation.Recent_Buffers) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_next_buffer"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.command_is_not_a_buffer_navigation_command"));
      end case;
   end Buffer_Navigation_Command_Availability;

   procedure Clear_Restore_Feedback_Current
     (S : in out Editor.State.State_Type)
      renames Editor.Executor.Clear_Restore_Feedback_Current;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   procedure Report_Success
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Success;

   procedure Execute_Switch_Buffer
     (S                : in out Editor.State.State_Type;
      Id               : Editor.Buffers.Buffer_Id;
      Recent_Traversal : Boolean := False;
      Emit_Feedback    : Boolean := True)
      renames Editor.Executor.File_Open_Commands.Execute_Switch_Buffer;

   procedure Activate_First_Buffer_In_Active_Group
     (S : in out Editor.State.State_Type)
   is
      Target : Editor.Buffers.Buffer_Id := Editor.Buffers.No_Buffer;
   begin
      if Editor.Buffers.Global_Has_Active_Buffer_Group then
         Target := Editor.Buffers.Global_First_Buffer_In_Group
           (Editor.Buffers.Global_Active_Buffer_Group);
         if Target /= Editor.Buffers.No_Buffer then
            Editor.Buffers.Global_Set_Active_Buffer (Target);
            Editor.Buffers.Load_Global_Active_Into_State (S);
         end if;
      end if;
   end Activate_First_Buffer_In_Active_Group;

   procedure Execute_Next_Buffer_Group
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      if not Editor.Buffers.Global_Has_Buffer_Groups then
         Report_Info (S, Localization.Text ("ui.no_buffer_groups"));
      else
         Editor.Buffers.Sync_Global_Active_From_State (S);
         Editor.Buffers.Global_Cycle_Active_Buffer_Group (True);
         Activate_First_Buffer_In_Active_Group (S);
         Report_Success (S, Localization.Text
                              ("ui.tpl.active_group_2", "global_active_buffer_group",
                               Editor.Buffers.Global_Active_Buffer_Group));
      end if;
   end Execute_Next_Buffer_Group;

   procedure Execute_Previous_Buffer_Group
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      if not Editor.Buffers.Global_Has_Buffer_Groups then
         Report_Info (S, Localization.Text ("ui.no_buffer_groups"));
      else
         Editor.Buffers.Sync_Global_Active_From_State (S);
         Editor.Buffers.Global_Cycle_Active_Buffer_Group (False);
         Activate_First_Buffer_In_Active_Group (S);
         Report_Success (S, Localization.Text
                              ("ui.tpl.active_group_2", "global_active_buffer_group",
                               Editor.Buffers.Global_Active_Buffer_Group));
      end if;
   end Execute_Previous_Buffer_Group;

   procedure Execute_Next_Buffer
     (S : in out Editor.State.State_Type)
   is
      Id : Editor.Buffers.Buffer_Id;
   begin
      --  Direct buffer navigation must continue as normal use.
      Clear_Restore_Feedback_Current (S);
      Editor.Buffers.Ensure_Global_Registry (S);
      if Editor.Buffers.Global_Count = 0 then
         Report_Info (S, Localization.Text ("ui.no_open_buffers"));
         return;
      elsif Editor.Buffers.Global_Count = 1 then
         Report_Info (S, Localization.Text ("ui.only_one_buffer_open"));
         return;
      end if;
      Id := Editor.Buffers.Global_Next_Buffer;
      if Id /= Editor.Buffers.No_Buffer then
         Execute_Switch_Buffer (S, Id);
      end if;
   end Execute_Next_Buffer;

   procedure Execute_Previous_Buffer
     (S : in out Editor.State.State_Type)
   is
      Id : Editor.Buffers.Buffer_Id;
   begin
      --  Direct buffer navigation must continue as normal use.
      Clear_Restore_Feedback_Current (S);
      Editor.Buffers.Ensure_Global_Registry (S);
      if Editor.Buffers.Global_Count = 0 then
         Report_Info (S, Localization.Text ("ui.no_open_buffers"));
         return;
      elsif Editor.Buffers.Global_Count = 1 then
         Report_Info (S, Localization.Text ("ui.only_one_buffer_open"));
         return;
      end if;
      Id := Editor.Buffers.Global_Previous_Buffer;
      if Id /= Editor.Buffers.No_Buffer then
         Execute_Switch_Buffer (S, Id);
      end if;
   end Execute_Previous_Buffer;

   procedure Execute_Previous_Recent_Buffer
     (S : in out Editor.State.State_Type)
   is
      Target : Editor.Recent_Buffers.Buffer_Key := Editor.Recent_Buffers.No_Buffer_Key;
      Active : Editor.Buffers.Buffer_Id := Editor.Buffers.No_Buffer;
      Attempts : Natural := 0;
      Limit : Natural := 0;
   begin
      Clear_Restore_Feedback_Current (S);
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Active := Editor.Buffers.Global_Active_Buffer;
      Limit := Editor.Buffers.Global_Count + Editor.Recent_Buffers.Count (S.Navigation.Recent_Buffers) + 1;

      if Editor.Buffers.Global_Count < 2 then
         Report_Info (S, Localization.Text ("ui.buffer_no_previous_buffer"));
         return;
      end if;

      loop
         Target := Editor.Recent_Buffers.Previous_Target
           (S.Navigation.Recent_Buffers, Natural (Active));
         exit when Target = Editor.Recent_Buffers.No_Buffer_Key;
         exit when Editor.Buffers.Global_Contains (Editor.Buffers.Buffer_Id (Target))
           and then Editor.Buffers.Buffer_Id (Target) /= Active;
         Editor.Recent_Buffers.Remove (S.Navigation.Recent_Buffers, Target);
         Attempts := Attempts + 1;
         exit when Attempts > Limit;
      end loop;

      if Target = Editor.Recent_Buffers.No_Buffer_Key
        or else not Editor.Buffers.Global_Contains (Editor.Buffers.Buffer_Id (Target))
        or else Editor.Buffers.Buffer_Id (Target) = Active
      then
         Report_Info (S, Localization.Text ("ui.buffer_no_previous_buffer"));
         return;
      end if;

      Execute_Switch_Buffer
        (S, Editor.Buffers.Buffer_Id (Target),
         Recent_Traversal => True,
         Emit_Feedback    => False);
      Report_Info (S, Localization.Text ("ui.buffer_previous"));
   end Execute_Previous_Recent_Buffer;

   procedure Execute_Next_Recent_Buffer
     (S : in out Editor.State.State_Type)
   is
      Target : Editor.Recent_Buffers.Buffer_Key := Editor.Recent_Buffers.No_Buffer_Key;
      Active : Editor.Buffers.Buffer_Id := Editor.Buffers.No_Buffer;
      Attempts : Natural := 0;
      Limit : Natural := 0;
   begin
      Clear_Restore_Feedback_Current (S);
      Editor.Buffers.Ensure_Global_Registry (S);
      Editor.Buffers.Sync_Global_Active_From_State (S);
      Active := Editor.Buffers.Global_Active_Buffer;
      Limit := Editor.Buffers.Global_Count + Editor.Recent_Buffers.Count (S.Navigation.Recent_Buffers) + 1;

      if Editor.Buffers.Global_Count < 2 then
         Report_Info (S, Localization.Text ("ui.buffer_no_next_buffer"));
         return;
      end if;

      loop
         Target := Editor.Recent_Buffers.Next_Target (S.Navigation.Recent_Buffers);
         exit when Target = Editor.Recent_Buffers.No_Buffer_Key;
         exit when Editor.Buffers.Global_Contains (Editor.Buffers.Buffer_Id (Target))
           and then Editor.Buffers.Buffer_Id (Target) /= Active;
         Editor.Recent_Buffers.Remove (S.Navigation.Recent_Buffers, Target);
         Attempts := Attempts + 1;
         exit when Attempts > Limit;
      end loop;

      if Target = Editor.Recent_Buffers.No_Buffer_Key
        or else not Editor.Buffers.Global_Contains (Editor.Buffers.Buffer_Id (Target))
        or else Editor.Buffers.Buffer_Id (Target) = Active
      then
         Report_Info (S, Localization.Text ("ui.buffer_no_next_buffer"));
         return;
      end if;

      Execute_Switch_Buffer
        (S, Editor.Buffers.Buffer_Id (Target),
         Recent_Traversal => True,
         Emit_Feedback    => False);
      Report_Info (S, Localization.Text ("ui.buffer_next"));
   end Execute_Next_Recent_Buffer;

end Editor.Executor.Buffer_Navigation_Commands;
