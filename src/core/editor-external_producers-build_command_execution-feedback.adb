with Ada.Calendar;
with Ada.Directories;
with Ada.Containers;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Streams;
with Ada.Streams.Stream_IO;
with Hostkit.Process;
with Editor.Image_Helpers;
with Editor.Build_Output_Details;
with Editor.Build_Process_Control;
with Editor.Build_Runner_Policy;
with Editor.State;
with Editor.External_Producers.Diagnostics;
with Editor.External_Producers.Diagnostic_Line_Parsing;
with Editor.External_Producers.Diagnostic_Line_Pipeline;
with Editor.External_Producers.Execution_Policy;
with Editor.External_Producers.Public_Build_Input_Validation;
with Editor.External_Producers.Request_Policies;
with Editor.External_Producers.Source_Metadata;
with Editor.External_Producers.Build_Types; use Editor.External_Producers.Build_Types;
with Editor.External_Producers.Build_Command_Execution.Output_Capture; use Editor.External_Producers.Build_Command_Execution.Output_Capture;
with Editor.External_Producers.Build_Command_Execution.Diagnostics; use Editor.External_Producers.Build_Command_Execution.Diagnostics;
with Editor.External_Producers.Build_Command_Execution.Preflight; use Editor.External_Producers.Build_Command_Execution.Preflight;
with Editor.External_Producers.Build_Command_Execution.Fixture_Gates; use Editor.External_Producers.Build_Command_Execution.Fixture_Gates;
with Editor.External_Producers.Build_Command_Execution.Real_Process; use Editor.External_Producers.Build_Command_Execution.Real_Process;
with Editor.External_Producers.Build_Command_Execution.Results; use Editor.External_Producers.Build_Command_Execution.Results;
with Editor.Localization;

package body Editor.External_Producers.Build_Command_Execution.Feedback is

   use type Ada.Containers.Count_Type;
   use type Editor.Build_Runner_Policy.Build_Cancellation_State;
   use Editor.External_Producers.Request_Policies;
   use Editor.External_Producers.Execution_Policy;

   function Build_Status_Label (Status : Build_Run_Status) return String is
   begin
      case Status is
         when Build_Run_Succeeded =>
            return Localization.Text ("ui.build_succeeded");
         when Build_Run_Failed =>
            return Localization.Text ("ui.build_failed");
         when Build_Run_Not_Available =>
            return Localization.Text ("ui.build_not_available");
         when Build_Run_Rejected =>
            return Localization.Text ("ui.build_rejected");
         when Build_Run_Execution_Error =>
            return Localization.Text ("ui.build_execution_error");
         when Build_Run_Timed_Out =>
            return Localization.Text ("ui.build_timed_out_2");
         when Build_Run_Cancelled =>
            return Localization.Text ("ui.build_cancelled_2");
         when Build_Run_Cancellation_Unsupported =>
            return Localization.Text ("ui.build_cancellation_unsupported");
         when Build_Run_Output_Truncated =>
            return Localization.Text ("ui.build_output_truncated_2");
      end case;
   end Build_Status_Label;

   function Real_Build_Tool_Fixture_Rejection_Feedback
     (Status : Real_Build_Tool_Fixture_Validation_Status) return String is
   begin
      case Status is
         when Real_Build_Fixture_Valid =>
            return Localization.Text ("ui.build_build_fixture_accepted");
         when Real_Build_Fixture_Rejected_Disabled =>
            return Localization.Text ("ui.build_real_build_fixture_disabled");
         when Real_Build_Fixture_Rejected_Implicit_Source =>
            return Localization.Text ("ui.build_explicit_build_request_required");
         when Real_Build_Fixture_Rejected_Working_Context =>
            return Localization.Text ("ui.build_working_directory_unsupported");
         when Real_Build_Fixture_Rejected_Shell =>
            return Localization.Text ("ui.build_shell_execution_disabled");
         when Real_Build_Fixture_Rejected_Opaque_Arguments =>
            return Localization.Text ("ui.build_structured_arguments_required");
         when Real_Build_Fixture_Not_Available =>
            return Localization.Text ("ui.build_build_fixture_unavailable");
         when Real_Build_Fixture_Rejected_Unknown_Fixture
            | Real_Build_Fixture_Rejected_Provenance
            | Real_Build_Fixture_Rejected_Custom_Tool
            | Real_Build_Fixture_Rejected_Ambiguous_Gate =>
            return Localization.Text ("ui.build_build_fixture_rejected");
      end case;
   end Real_Build_Tool_Fixture_Rejection_Feedback;

   function Build_Build_Command_Feedback
     (Build_Result      : Build_Run_Result;
      Diagnostic_Result : Diagnostic_Line_Command_Result) return String
   is
      Accepted : constant Natural :=
        Diagnostic_Result.Ingestion.Ingestion_Result.Accepted_Count;
      Rejected : constant Natural :=
        Diagnostic_Result.Ingestion.Parse_Rejected_Malformed_Count;
      Ignored : constant Natural :=
        Diagnostic_Result.Ingestion.Parse_Ignored_Blank_Count
        + Diagnostic_Result.Ingestion.Parse_Ignored_Unrecognized_Count;
      Message : Unbounded_String :=
        To_Unbounded_String
          (case Build_Result.Status is
              when Build_Run_Timed_Out =>
                 Localization.Text ("ui.build_failed_timed_out"),
              when Build_Run_Cancelled =>
                 Localization.Text ("ui.build_cancelled"),
              when Build_Run_Cancellation_Unsupported =>
                 Localization.Text ("ui.build_unavailable_cancellation_unsupported"),
              when others =>
                 Build_Status_Label (Build_Result.Status));
   begin
      if Accepted > 0
        and then Build_Result.Status in Build_Run_Succeeded | Build_Run_Failed | Build_Run_Execution_Error
      then
         Append
           (Source => Message,
            New_Item => To_Unbounded_String
              (Localization.Text
                 ("ui.tpl.ingested_diagnostics", "accepted",
                  Localization.Number (Accepted))));
      elsif Build_Result.Status in Build_Run_Succeeded | Build_Run_Failed
        and then Diagnostic_Result.Ingestion.Parse_Input_Count > 0
      then
         Append
           (Source => Message,
            New_Item => To_Unbounded_String (Localization.Text ("ui.build_feedback.no_diagnostics_parsed")));
         if Ignored > 0 then
            Append
              (Source => Message,
               New_Item => To_Unbounded_String
                 (Localization.Text
                    ("ui.tpl.ignored_lines", "ignored",
                     Localization.Number (Ignored))));
         end if;
      end if;

      if Accepted = 0 and then Rejected > 0 then
         Append
           (Source => Message,
            New_Item => To_Unbounded_String
              (Localization.Text
                 ("ui.tpl.rejected_malformed_lines", "rejected",
                  Localization.Number (Rejected))));
      end if;

      return To_String (Message);
   end Build_Build_Command_Feedback;

   function Build_Gated_Build_Command_Feedback
     (Build_Result                  : Build_Run_Result;
      Diagnostic_Result             : Diagnostic_Line_Command_Result;
      Diagnostics_Ingestion_Used    : Boolean;
      Diagnostics_Ingestion_Allowed : Boolean) return String
   is
      Message : Unbounded_String :=
        To_Unbounded_String
          (Build_Build_Command_Feedback (Build_Result, Diagnostic_Result));
   begin
      if not Diagnostics_Ingestion_Allowed then
         if Build_Result.Status in Build_Run_Succeeded | Build_Run_Failed then
            return Localization.Text
                     ("ui.tpl.diagnostics_ingestion_disabled", "build_status_label",
                      Build_Status_Label (Build_Result.Status));
         else
            return Localization.Text ("ui.build_diagnostics_ingestion_disabled");
         end if;
      end if;

      if Build_Result.Status = Build_Run_Not_Available
        and then Diagnostic_Result.Ingestion.Parse_Input_Count = 0
      then
         return Localization.Text ("ui.build_real_execution_unavailable");
      end if;

      return To_String (Message);
   end Build_Gated_Build_Command_Feedback;

   function Build_User_Opt_In_Build_Feedback
     (Result : Build_Preflight_Result) return String
   is
   begin
      if Result.Build_Request_Status /= Build_Request_Valid then
         if Result.Build_Request_Status = Build_Request_Rejected_Provenance
           or else Result.Build_Request_Status = Build_Request_Rejected_Unknown_Provenance
         then
            return Localization.Text ("ui.build_user_opt_in_required");
         else
            return Build_Request_Rejection_Feedback (Result.Build_Request_Status);
         end if;
      elsif Result.Process_Request_Status /= Process_Request_Valid then
         if Result.Process_Request_Status = Process_Request_Rejected_Execution_Disabled then
            return Localization.Text ("ui.build_real_build_execution_disabled");
         else
            return Process_Request_Rejection_Feedback
              (Result.Process_Request_Status);
         end if;
      else
         return Localization.Text ("ui.build_accepted");
      end if;
   end Build_User_Opt_In_Build_Feedback;

   function Build_User_Opt_In_Command_Feedback
     (Status : User_Opt_In_Build_Command_Context_Status;
      Result : Build_Command_Result) return String
   is
      Ingested : constant Natural :=
        Result.Diagnostic_Result.Ingestion.Ingestion_Result.Accepted_Count;
   begin
      case Status is
         when User_Build_Context_Valid =>
            case Result.Build_Result.Status is
               when Build_Run_Succeeded =>
                  if Ingested > 0 then
                     return Localization.Text
                              ("ui.tpl.build_succeeded_ingested_diagnostics", "ingested",
                               Localization.Number (Ingested));
                  else
                     return Localization.Text ("ui.build_succeeded");
                  end if;
               when Build_Run_Failed =>
                  if Ingested > 0 then
                     return Localization.Text
                              ("ui.tpl.build_failed_ingested_diagnostics", "ingested",
                               Localization.Number (Ingested));
                  else
                     return Localization.Text ("ui.build_failed");
                  end if;
               when Build_Run_Not_Available =>
                  return Localization.Text ("ui.build_real_execution_unavailable");
               when Build_Run_Rejected =>
                  return Localization.Text ("ui.build_rejected");
               when Build_Run_Execution_Error =>
                  return Localization.Text ("ui.build_execution_error");
               when Build_Run_Timed_Out =>
                  return Localization.Text ("ui.build_failed_timed_out");
               when Build_Run_Cancelled =>
                  return Localization.Text ("ui.build_cancelled");
               when Build_Run_Cancellation_Unsupported =>
                  return Localization.Text ("ui.build_unavailable_cancellation_unsupported");
               when Build_Run_Output_Truncated =>
                  return Localization.Text ("ui.build_output_truncated_2");
            end case;
         when User_Build_Context_Rejected_Missing_Context
            | User_Build_Context_Rejected_Missing_Request
            | User_Build_Context_Rejected_Provenance =>
            return Localization.Text ("ui.build_user_opt_in_required");
         when User_Build_Context_Rejected_Missing_Gate =>
            return Localization.Text ("ui.build_real_build_execution_disabled");
         when User_Build_Context_Rejected_Missing_Consent =>
            return Localization.Text ("ui.build_execution_consent_required");
         when User_Build_Context_Rejected_Implicit_Source =>
            return Localization.Text ("ui.build_explicit_build_request_required");
         when User_Build_Context_Rejected_Custom_Tool =>
            return Localization.Text ("ui.build_custom_build_tool_not_supported");
         when User_Build_Context_Rejected_Opaque_Arguments =>
            return Localization.Text ("ui.build_structured_arguments_required");
         when User_Build_Context_Rejected_Shell =>
            return Localization.Text ("ui.build_shell_execution_disabled");
         when User_Build_Context_Rejected_Working_Context =>
            return Localization.Text ("ui.build_working_directory_unsupported");
         when User_Build_Context_Rejected_Ambiguous_Execution_Path =>
            return Localization.Text ("ui.build_invalid_build_command_context");
      end case;
   end Build_User_Opt_In_Command_Feedback;

   function Build_Real_Build_Tool_Fixture_Feedback
     (Build_Result      : Build_Run_Result;
      Diagnostic_Result : Diagnostic_Line_Command_Result) return String
   is
   begin
      if Build_Result.Status = Build_Run_Not_Available then
         return Localization.Text ("ui.build_build_fixture_unavailable");
      elsif Build_Result.Status = Build_Run_Rejected then
         return Localization.Text ("ui.build_build_fixture_rejected");
      elsif Build_Result.Status in Build_Run_Succeeded | Build_Run_Failed
        and then Diagnostic_Result.Ingestion.Parse_Input_Count > 0
        and then Diagnostic_Result.Ingestion.Ingestion_Result.Accepted_Count = 0
      then
         return Localization.Text
                  ("ui.tpl.no_diagnostics_parsed", "build_status_label",
                   Build_Status_Label (Build_Result.Status));
      else
         return Build_Build_Command_Feedback (Build_Result, Diagnostic_Result);
      end if;
   end Build_Real_Build_Tool_Fixture_Feedback;

   function Process_Fixture_Rejection_Feedback
     (Status : Process_Fixture_Validation_Status) return String
   is
   begin
      case Status is
         when Fixture_Request_Valid =>
            return Localization.Text ("ui.build_fixture_accepted");
         when Fixture_Request_Rejected_Disabled =>
            return Localization.Text ("ui.build_fixture_execution_disabled");
         when Fixture_Request_Not_Available =>
            return Localization.Text ("ui.build_fixture_unavailable");
         when Fixture_Request_Rejected_Unknown_Fixture
            | Fixture_Request_Rejected_Shell
            | Fixture_Request_Rejected_Opaque_Arguments
            | Fixture_Request_Rejected_Invalid_Argument
            | Fixture_Request_Rejected_Output_Limit =>
            return Localization.Text ("ui.build_fixture_rejected");
      end case;
   end Process_Fixture_Rejection_Feedback;


end Editor.External_Producers.Build_Command_Execution.Feedback;
