with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Availability_Metadata;
with Editor.Command_Execution;
with Editor.Executor;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.External_Producers;
with Editor.External_Producers.Build_Types;
with Editor.External_Producers.Build_Requests;
with Editor.Project;
with Editor.Render_Cache;
with Editor.State;
with Editor.Terminal_Tasks;
with Editor.Localization;

package body Editor.Executor.Terminal_Commands is

   use type Editor.Command_Ids.Command_Id;
   use type Editor.External_Producers.Build_Types.Process_Run_Status;

   function Terminal_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Run_Project
            | Editor.Command_Ids.Command_Run_Tests =>
            if not Editor.Project.Has_Project (S.Project_Runtime.Project) then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_project_is_open"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Terminal_Toggle
            | Editor.Command_Ids.Command_Terminal_Show
            | Editor.Command_Ids.Command_Terminal_Hide
            | Editor.Command_Ids.Command_Terminal_Focus
            | Editor.Command_Ids.Command_Terminal_Clear
            | Editor.Command_Ids.Command_Terminal_Clear_Output =>
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Terminal_Select_Next_Task
            | Editor.Command_Ids.Command_Terminal_Select_Previous_Task
            | Editor.Command_Ids.Command_Terminal_Run_Selected_Task =>
            if not Editor.Terminal_Tasks.Has_Selected_Task
              (S.Build.Terminal_Tasks)
            then
               return Editor.Commands.Availability_Metadata.Unavailable
                 (Localization.Text ("ui.no_terminal_task_selected"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Terminal_Rerun_Last_Task =>
            if not Editor.Terminal_Tasks.Can_Rerun_Last (S.Build.Terminal_Tasks) then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_terminal_task_has_run"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Terminal_Cancel_Task =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.no_cancellable_terminal_task_is_running_2"));

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.command_is_not_a_terminal_command"));
      end case;
   end Terminal_Command_Availability;

   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String) renames Editor.Executor.Shared_Services.Report_Info;

   procedure Ensure_Terminal_Project_Tasks
     (S : in out Editor.State.State_Type)
   is
   begin
      if Editor.Project.Has_Project (S.Project_Runtime.Project) then
         Editor.Terminal_Tasks.Ensure_Project_Default_Tasks
           (S.Build.Terminal_Tasks, Editor.Project.Root_Path (S.Project_Runtime.Project));
      end if;
   end Ensure_Terminal_Project_Tasks;

   function Terminal_Process_Status_Message
     (Status : Editor.External_Producers.Build_Types.Process_Run_Status) return String
   is
   begin
      case Status is
         when Editor.External_Producers.Build_Types.Process_Run_Succeeded =>
            return Localization.Text ("ui.terminal_task_succeeded");
         when Editor.External_Producers.Build_Types.Process_Run_Failed
            | Editor.External_Producers.Build_Types.Process_Run_Execution_Error
            | Editor.External_Producers.Build_Types.Process_Run_Output_Truncated =>
            return Localization.Text ("ui.terminal_task_failed");
         when Editor.External_Producers.Build_Types.Process_Run_Not_Available =>
            return Localization.Text ("ui.terminal_task_is_not_available");
         when Editor.External_Producers.Build_Types.Process_Run_Rejected =>
            return Localization.Text ("ui.terminal_task_rejected");
         when Editor.External_Producers.Build_Types.Process_Run_Timed_Out =>
            return Localization.Text ("ui.terminal_task_timed_out");
         when Editor.External_Producers.Build_Types.Process_Run_Cancelled =>
            return Localization.Text ("ui.terminal_task_cancelled");
         when Editor.External_Producers.Build_Types.Process_Run_Cancellation_Unsupported =>
            return Localization.Text ("ui.terminal_task_cancellation_is_not_supported");
      end case;
   end Terminal_Process_Status_Message;

   function Terminal_Process_Policy
      return Editor.External_Producers.Build_Types.Process_Execution_Policy
   is
   begin
      return
        (Mode                     =>
           Editor.External_Producers.Build_Types.Process_Execution_Real_Allowed,
         Allow_Real_Execution     => True,
         Allow_Shell              => False,
         Max_Output_Bytes         => 262_144,
         Require_Absolute_Program => False,
         Timeout_Milliseconds     => 600_000);
   end Terminal_Process_Policy;

   function Result_For_Process_Status
     (Id     : Editor.Command_Ids.Command_Id;
      Status : Editor.External_Producers.Build_Types.Process_Run_Status)
      return Editor.Command_Execution.Command_Execution_Result
   is
   begin
      if Status = Editor.External_Producers.Build_Types.Process_Run_Succeeded then
         return Editor.Command_Execution.Executed (Id);
      elsif Status = Editor.External_Producers.Build_Types.Process_Run_Not_Available then
         return Editor.Command_Execution.Unavailable (Id);
      else
         return Editor.Command_Execution.Failed (Id);
      end if;
   end Result_For_Process_Status;

   function Execute_Project_Task_Command
     (S  : in out Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Command_Execution.Command_Execution_Result
   is
      Profile : constant Editor.Terminal_Tasks.Terminal_Task_Profile :=
        (if Id = Editor.Command_Ids.Command_Run_Project
         then Editor.Terminal_Tasks.Task_Profile_Run
         else Editor.Terminal_Tasks.Task_Profile_Test);
      Selected : Boolean := False;
      Result   : Editor.External_Producers.Build_Types.Process_Run_Result;
   begin
      Ensure_Terminal_Project_Tasks (S);
      Selected :=
        Editor.Terminal_Tasks.Select_First_Profile
          (S.Build.Terminal_Tasks, Profile);
      if not Selected then
         Report_Info (S, Localization.Text ("ui.project_task_unavailable"));
         Editor.Render_Cache.Invalidate_All;
         return Editor.Command_Execution.Unavailable (Id);
      end if;

      Editor.Terminal_Tasks.Show (S.Build.Terminal_Tasks);
      Result :=
        Editor.External_Producers.Build_Requests.Execute_Process_Request_Real_Gated
          (Editor.Terminal_Tasks.Selected_Task_Request (S.Build.Terminal_Tasks),
           Terminal_Process_Policy);
      Editor.Terminal_Tasks.Run_Selected_With_Result
        (S.Build.Terminal_Tasks, Result);
      Report_Info (S, Terminal_Process_Status_Message (Result.Status));
      Editor.Render_Cache.Invalidate_All;
      return Result_For_Process_Status (Id, Result.Status);
   end Execute_Project_Task_Command;

   function Execute_Terminal_Command
     (S  : in out Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Command_Execution.Command_Execution_Result
   is
   begin
      case Id is
         when Editor.Command_Ids.Command_Terminal_Toggle =>
            Editor.Terminal_Tasks.Toggle (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_toggled"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Show =>
            Editor.Terminal_Tasks.Show (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_shown"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Hide =>
            Editor.Terminal_Tasks.Hide (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_hidden"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Focus =>
            Editor.Terminal_Tasks.Focus (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_focused"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Clear =>
            Editor.Terminal_Tasks.Clear (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_tasks_cleared"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Clear_Output =>
            Editor.Terminal_Tasks.Clear_Output (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_output_cleared_sentence"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Select_Next_Task =>
            Editor.Terminal_Tasks.Select_Next (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_task_selection_changed"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Select_Previous_Task =>
            Editor.Terminal_Tasks.Select_Previous (S.Build.Terminal_Tasks);
            Report_Info (S, Localization.Text ("ui.terminal_task_selection_changed"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Executed (Id);

         when Editor.Command_Ids.Command_Terminal_Run_Selected_Task =>
            declare
               Result : constant Editor.External_Producers.Build_Types.Process_Run_Result :=
                 Editor.External_Producers.Build_Requests.Execute_Process_Request_Real_Gated
                   (Editor.Terminal_Tasks.Selected_Task_Request
                      (S.Build.Terminal_Tasks),
                    Terminal_Process_Policy);
            begin
               Editor.Terminal_Tasks.Run_Selected_With_Result
                 (S.Build.Terminal_Tasks, Result);
               Report_Info (S, Terminal_Process_Status_Message (Result.Status));
               Editor.Render_Cache.Invalidate_All;
               return Result_For_Process_Status (Id, Result.Status);
            end;

         when Editor.Command_Ids.Command_Terminal_Rerun_Last_Task =>
            declare
               Result : constant Editor.External_Producers.Build_Types.Process_Run_Result :=
                 Editor.External_Producers.Build_Requests.Execute_Process_Request_Real_Gated
                   (Editor.Terminal_Tasks.Last_Task_Request
                      (S.Build.Terminal_Tasks),
                    Terminal_Process_Policy);
            begin
               Editor.Terminal_Tasks.Rerun_Last_With_Result
                 (S.Build.Terminal_Tasks, Result);
               Report_Info (S, Terminal_Process_Status_Message (Result.Status));
               Editor.Render_Cache.Invalidate_All;
               return Result_For_Process_Status (Id, Result.Status);
            end;

         when Editor.Command_Ids.Command_Terminal_Cancel_Task =>
            Report_Info (S, Localization.Text ("ui.no_cancellable_terminal_task_is_running"));
            Editor.Render_Cache.Invalidate_All;
            return Editor.Command_Execution.Unavailable (Id);

         when others =>
            return Editor.Command_Execution.No_Op (Id);
      end case;
   end Execute_Terminal_Command;

end Editor.Executor.Terminal_Commands;
