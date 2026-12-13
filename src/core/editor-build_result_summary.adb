with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Localization;

package body Editor.Build_Result_Summary is

   function Empty_Summary return Latest_Build_Result_Summary is
   begin
      return (others => <>);
   end Empty_Summary;

   function Retain_Pre_Run_Unavailable_Summary return Boolean is
   begin
      return True;
   end Retain_Pre_Run_Unavailable_Summary;

   function Canonicalize_Latest_Build_Result_Summary
     (Summary : Latest_Build_Result_Summary)
      return Latest_Build_Result_Summary
   is
      Result : Latest_Build_Result_Summary := Summary;
   begin
      if not Result.Has_Result then
         return Empty_Summary;
      end if;

      if Result.Kind = Build_Result_Summary_None then
         Result.Has_Result := False;
         return Empty_Summary;
      end if;

      if not Result.Has_Exit_Code then
         Result.Exit_Code_If_Available := 0;
      end if;

      if not Result.Has_Diagnostics_Count then
         Result.Diagnostics_Count_If_Available := 0;
      end if;

      if not Result.Has_Diagnostics_Severity_Counts then
         Result.Diagnostics_Error_Count := 0;
         Result.Diagnostics_Warning_Count := 0;
         Result.Diagnostics_Info_Count := 0;
         Result.Diagnostics_Note_Count := 0;
         Result.Diagnostics_Unknown_Count := 0;
      end if;

      if not Result.Has_Duration then
         Result.Duration_Milliseconds := 0;
      end if;

      if Result.Diagnostics_Ingestion_Status = Diagnostics_Ingestion_Succeeded
        and then Result.Has_Diagnostics_Count
        and then Result.Diagnostics_Count_If_Available = 0
      then
         Result.Diagnostics_Ingestion_Status := Diagnostics_Ingestion_No_Diagnostics;
      elsif Result.Diagnostics_Ingestion_Status = Diagnostics_Ingestion_Parse_Partial
        and then ((not Result.Has_Diagnostics_Count)
                  or else Result.Diagnostics_Count_If_Available = 0)
      then
         Result.Diagnostics_Ingestion_Status := Diagnostics_Ingestion_Failed;
      end if;

      if Result.Diagnostics_Ingestion_Status in
        Diagnostics_Ingestion_Not_Requested | Diagnostics_Ingestion_Disabled |
        Diagnostics_Ingestion_Failed
      then
         Result.Has_Diagnostics_Count := False;
         Result.Diagnostics_Count_If_Available := 0;
         Result.Has_Diagnostics_Severity_Counts := False;
         Result.Diagnostics_Error_Count := 0;
         Result.Diagnostics_Warning_Count := 0;
         Result.Diagnostics_Info_Count := 0;
         Result.Diagnostics_Note_Count := 0;
         Result.Diagnostics_Unknown_Count := 0;
      elsif Result.Diagnostics_Ingestion_Status = Diagnostics_Ingestion_No_Diagnostics then
         Result.Has_Diagnostics_Count := True;
         Result.Diagnostics_Count_If_Available := 0;
         Result.Has_Diagnostics_Severity_Counts := False;
         Result.Diagnostics_Error_Count := 0;
         Result.Diagnostics_Warning_Count := 0;
         Result.Diagnostics_Info_Count := 0;
         Result.Diagnostics_Note_Count := 0;
         Result.Diagnostics_Unknown_Count := 0;
      end if;

      --  distinction: truncation means an output stream exceeded a
      --  configured bound; partial means capture ended early because the
      --  invocation timed out or was cancelled.  Do not conflate them.
      Result.Output_Partial :=
        Result.Output_Partial or else
        Result.Timed_Out or else
        Result.Cancelled;

      return Result;
   end Canonicalize_Latest_Build_Result_Summary;

   function Clear_Stale_Build_Result_Summary_Fields
     (Summary : Latest_Build_Result_Summary)
      return Latest_Build_Result_Summary
   is
   begin
      return Canonicalize_Latest_Build_Result_Summary (Summary);
   end Clear_Stale_Build_Result_Summary_Fields;

   function Replace_Latest_Build_Result_Summary
     (Current : Latest_Build_Result_Summary;
      Next    : Latest_Build_Result_Summary)
      return Latest_Build_Result_Summary
   is
      pragma Unreferenced (Current);
   begin
      return Canonicalize_Latest_Build_Result_Summary (Next);
   end Replace_Latest_Build_Result_Summary;

   function Build_Summary
     (Kind           : Build_Result_Summary_Kind;
      Invocation_Label : String;
      Tool_Kind      : Build_Result_Tool_Kind;
      Request_Mode   : Build_Result_Request_Mode;
      Working_Context_Label : String;
      Runner_Status_Label : String;
      Primary_Message : String;
      Exit_Code       : Integer := 0;
      Has_Exit_Code   : Boolean := False;
      Timed_Out       : Boolean := False;
      Cancelled       : Boolean := False;
      Cancellation_Unsupported : Boolean := False;
      Stdout_Truncated : Boolean := False;
      Stderr_Truncated : Boolean := False;
      Output_Partial   : Boolean := False;
      Diagnostics_Ingestion_Status : Diagnostics_Ingestion_Summary_Status :=
        Diagnostics_Ingestion_Not_Requested;
      Diagnostics_Count : Natural := 0;
      Has_Diagnostics_Count : Boolean := False;
      Diagnostics_Error_Count : Natural := 0;
      Diagnostics_Warning_Count : Natural := 0;
      Diagnostics_Info_Count : Natural := 0;
      Diagnostics_Note_Count : Natural := 0;
      Diagnostics_Unknown_Count : Natural := 0;
      Has_Diagnostics_Severity_Counts : Boolean := False;
      Duration_Milliseconds : Natural := 0;
      Has_Duration : Boolean := False)
      return Latest_Build_Result_Summary
   is
   begin
      return Canonicalize_Latest_Build_Result_Summary
        ((Has_Result => True,
         Kind => Kind,
         Invocation_Label => To_Unbounded_String (Invocation_Label),
         Tool_Kind => Tool_Kind,
         Request_Mode => Request_Mode,
         Working_Context_Label => To_Unbounded_String (Working_Context_Label),
         Runner_Status_Label => To_Unbounded_String (Runner_Status_Label),
         Exit_Code_If_Available => Exit_Code,
         Has_Exit_Code => Has_Exit_Code,
         Timed_Out => Timed_Out,
         Cancelled => Cancelled,
         Cancellation_Unsupported => Cancellation_Unsupported,
         Stdout_Truncated => Stdout_Truncated,
         Stderr_Truncated => Stderr_Truncated,
         Output_Partial => Output_Partial or else Timed_Out or else Cancelled,
         Diagnostics_Ingestion_Status => Diagnostics_Ingestion_Status,
         Diagnostics_Count_If_Available => Diagnostics_Count,
         Has_Diagnostics_Count => Has_Diagnostics_Count,
         Diagnostics_Error_Count => Diagnostics_Error_Count,
         Diagnostics_Warning_Count => Diagnostics_Warning_Count,
         Diagnostics_Info_Count => Diagnostics_Info_Count,
         Diagnostics_Note_Count => Diagnostics_Note_Count,
         Diagnostics_Unknown_Count => Diagnostics_Unknown_Count,
         Has_Diagnostics_Severity_Counts => Has_Diagnostics_Severity_Counts,
         Duration_Milliseconds => Duration_Milliseconds,
         Has_Duration => Has_Duration,
         Primary_Message => To_Unbounded_String (Primary_Message)));
   end Build_Summary;

   function Summary_From_Unavailable_Message
     (Message : String) return Latest_Build_Result_Summary
   is
   begin
      return Build_Summary
        (Kind => Build_Result_Summary_Unavailable,
         Invocation_Label => "build.run",
         Tool_Kind => Build_Result_No_Tool,
         Request_Mode => Build_Result_Request_None,
         Working_Context_Label => "",
         Runner_Status_Label => Localization.Text ("ui.not_available"),
         Primary_Message => Message,
         Diagnostics_Ingestion_Status => Diagnostics_Ingestion_Not_Requested);
   end Summary_From_Unavailable_Message;

   function Status_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      if not Summary.Has_Result then
         return Localization.Text ("ui.no_build_result_yet");
      end if;
      case Summary.Kind is
         when Build_Result_Summary_None => return Localization.Text ("ui.no_build_result_yet");
         when Build_Result_Summary_Succeeded => return Localization.Text ("ui.build_succeeded_2");
         when Build_Result_Summary_Failed => return Localization.Text ("ui.build_failed_2");
         when Build_Result_Summary_Unavailable => return
           Localization.Text ("ui.build_unavailable_check_the_build_panel_run_availability_rea");
         when Build_Result_Summary_Timed_Out => return Localization.Text ("ui.build_timed_out");
         when Build_Result_Summary_Cancelled => return Localization.Text ("ui.build_cancelled");
         when Build_Result_Summary_Output_Truncated => return Localization.Text ("ui.build_output_truncated");
      end case;
   end Status_Label;

   function Tool_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      case Summary.Tool_Kind is
         when Build_Result_GPRbuild_Tool => return "gprbuild";
         when Build_Result_Alire_Tool => return "alire";
         when Build_Result_Custom_Tool => return Localization.Text ("ui.build_result_summary.custom");
         when Build_Result_No_Tool => return Localization.Text ("ui.build_result_summary.no_tool");
      end case;
   end Tool_Label;

   function Command_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Length (Summary.Invocation_Label) = 0 then
         return Localization.Text ("ui.command_unavailable_2");
      end if;
      return To_String (Summary.Invocation_Label);
   end Command_Label;

   function Request_Mode_Label
     (Summary : Latest_Build_Result_Summary) return String
   is
   begin
      case Summary.Request_Mode is
         when Build_Result_Request_None => return Localization.Text ("ui.build_result_summary.no_request");
         when Build_Result_Request_Manual => return Localization.Text ("ui.manual_request");
         when Build_Result_Request_Candidate_Derived =>
            return Localization.Text ("ui.build_result_summary.candidate_derived_request");
         when Build_Result_Request_Test_Or_Internal =>
            return Localization.Text ("ui.build_result_summary.test_internal_request");
      end case;
   end Request_Mode_Label;

   function Duration_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Has_Duration then
         if Summary.Duration_Milliseconds < 1_000 then
            return Localization.Text
                     ("ui.tpl.duration_ms", "duration_milliseconds",
                      Localization.Number (Summary.Duration_Milliseconds));
         else
            declare
               Tenths : constant Natural :=
                 (Summary.Duration_Milliseconds + 50) / 100;
            begin
               return Localization.Text
                        ("ui.build_result_summary.duration_seconds",
                         Arguments =>
                           [Localization.Argument_Of ("seconds", Localization.Number (Tenths / 10)),
                            Localization.Argument_Of ("tenths", Localization.Number (Tenths mod 10))]);
            end;
         end if;
      end if;
      return Localization.Text ("ui.build_result_summary.duration_unavailable");
   end Duration_Label;

   function Working_Context_Label
     (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Length (Summary.Working_Context_Label) = 0 then
         return Localization.Text ("ui.build_result_summary.no_project_working_context");
      end if;
      return To_String (Summary.Working_Context_Label);
   end Working_Context_Label;

   function Exit_Code_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Has_Exit_Code then
         return Integer'Image (Summary.Exit_Code_If_Available);
      end if;
      return Localization.Text ("ui.build_result_summary.exit_code_unavailable");
   end Exit_Code_Label;

   function Timeout_Label (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Timed_Out then
         return Localization.Text ("ui.timed_out");
      end if;
      return Localization.Text ("ui.build_result_summary.not_timed_out");
   end Timeout_Label;

   function Cancellation_Label
     (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Cancelled then
         return Localization.Text ("ui.cancelled");
      elsif Summary.Cancellation_Unsupported then
         return Localization.Text ("ui.build_command.cancellation_unsupported");
      end if;
      return Localization.Text ("ui.build_result_summary.not_cancelled");
   end Cancellation_Label;

   function Truncation_Label
     (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Stdout_Truncated and then Summary.Stderr_Truncated then
         return Localization.Text ("ui.build_result_summary.stdout_and_stderr_truncated");
      elsif Summary.Stdout_Truncated then
         return Localization.Text ("ui.build_result_summary.stdout_truncated");
      elsif Summary.Stderr_Truncated then
         return Localization.Text ("ui.build_result_summary.stderr_truncated");
      end if;
      return Localization.Text ("ui.build_result_summary.output_not_truncated");
   end Truncation_Label;

   function Partial_Output_Label
     (Summary : Latest_Build_Result_Summary) return String is
   begin
      if Summary.Timed_Out then
         return Localization.Text ("ui.build_result_summary.timed_out_output_incomplete");
      elsif Summary.Cancelled then
         return Localization.Text ("ui.build_result_summary.cancelled_output_incomplete");
      elsif Summary.Output_Partial
        and then not Summary.Stdout_Truncated
        and then not Summary.Stderr_Truncated
      then
         return Localization.Text ("ui.partial_output_captured");
      end if;
      return Localization.Text ("ui.build_result_summary.output_complete");
   end Partial_Output_Label;

   function Diagnostics_Label
     (Summary : Latest_Build_Result_Summary) return String is
   begin
      case Summary.Diagnostics_Ingestion_Status is
         when Diagnostics_Ingestion_Not_Requested =>
            return Localization.Text ("ui.diagnostics_not_requested_sentence");
         when Diagnostics_Ingestion_Disabled =>
            return Localization.Text ("ui.diagnostics_ingestion_disabled_sentence");
         when Diagnostics_Ingestion_Succeeded =>
            if Summary.Has_Diagnostics_Count then
               if Summary.Diagnostics_Count_If_Available = 0 then
                  return Localization.Text ("ui.no_diagnostics_sentence");
               else
                  if Summary.Has_Diagnostics_Severity_Counts then
                     return Localization.Text
                              ("ui.tpl.diagnostics_produced_errors_warnings_info_notes_un",
                               Arguments =>
                                 [Localization.Argument_Of
                                    ("diagnostics_count_if_available",
                                     Localization.Number (Summary.Diagnostics_Count_If_Available)),
                                  Localization.Argument_Of
                                    ("diagnostics_error_count",
                                     Localization.Number (Summary.Diagnostics_Error_Count)),
                                  Localization.Argument_Of
                                    ("diagnostics_warning_count",
                                     Localization.Number (Summary.Diagnostics_Warning_Count)),
                                  Localization.Argument_Of
                                    ("diagnostics_info_count",
                                     Localization.Number (Summary.Diagnostics_Info_Count)),
                                  Localization.Argument_Of
                                    ("diagnostics_note_count",
                                     Localization.Number (Summary.Diagnostics_Note_Count)),
                                  Localization.Argument_Of
                                    ("diagnostics_unknown_count",
                                     Localization.Number (Summary.Diagnostics_Unknown_Count))]);
                  else
                     return Localization.Text
                              ("ui.tpl.diagnostics_produced", "diagnostics_count_if_available",
                               Localization.Number (Summary.Diagnostics_Count_If_Available));
                  end if;
               end if;
            else
               return Localization.Text ("ui.diagnostics_produced");
            end if;
         when Diagnostics_Ingestion_No_Diagnostics =>
            return Localization.Text ("ui.no_diagnostics_sentence");
         when Diagnostics_Ingestion_Parse_Partial =>
            return Localization.Text ("ui.diagnostics_parsed_partially_review_output_for_details");
         when Diagnostics_Ingestion_Failed =>
            return Localization.Text ("ui.diagnostics_ingestion_failed_review_output_for_details");
      end case;
   end Diagnostics_Label;

   function Diagnostics_Error_Count_Label
     (Summary : Latest_Build_Result_Summary) return String
   is
   begin
      if Summary.Has_Diagnostics_Severity_Counts then
         return Localization.Text
                  ("ui.tpl.errors", "diagnostics_error_count",
                   Localization.Number (Summary.Diagnostics_Error_Count));
      elsif Summary.Has_Diagnostics_Count
        and then Summary.Diagnostics_Count_If_Available = 0
      then
         return Localization.Text ("ui.tpl.errors", "diagnostics_error_count", Localization.Number (Natural'(0)));
      end if;
      return Localization.Text ("ui.build_result_summary.errors_unavailable");
   end Diagnostics_Error_Count_Label;

   function Diagnostics_Warning_Count_Label
     (Summary : Latest_Build_Result_Summary) return String
   is
   begin
      if Summary.Has_Diagnostics_Severity_Counts then
         return Localization.Text
                  ("ui.tpl.warnings", "diagnostics_warning_count",
                   Localization.Number (Summary.Diagnostics_Warning_Count));
      elsif Summary.Has_Diagnostics_Count
        and then Summary.Diagnostics_Count_If_Available = 0
      then
         return Localization.Text ("ui.tpl.warnings", "diagnostics_warning_count", Localization.Number (Natural'(0)));
      end if;
      return Localization.Text ("ui.build_result_summary.warnings_unavailable");
   end Diagnostics_Warning_Count_Label;

   function Summary_Row_Label
     (Summary : Latest_Build_Result_Summary) return String
   is
      Result : Unbounded_String;

      procedure Append_Part (Text : String) is
      begin
         if Text'Length > 0 then
            if Length (Result) > 0 then
               Append (Result, " | ");
            end if;
            Append (Result, Text);
         end if;
      end Append_Part;
   begin
      if not Summary.Has_Result then
         return Localization.Text ("ui.no_build_result_yet");
      end if;

      Append_Part (Status_Label (Summary));
      Append_Part (Command_Label (Summary));
      Append_Part (Tool_Label (Summary));
      Append_Part (Request_Mode_Label (Summary));

      if Summary.Has_Exit_Code then
         Append_Part
           (Localization.Text
              ("ui.tpl.exit", "exit_code_if_available",
               Ada.Strings.Fixed.Trim (Integer'Image (Summary.Exit_Code_If_Available), Ada.Strings.Both)));
      end if;

      if Summary.Has_Duration then
         Append_Part (Duration_Label (Summary));
      end if;

      if Summary.Has_Diagnostics_Count then
         Append_Part
           (Localization.Text
              ("ui.tpl.diagnostics", "diagnostics_count_if_available",
               Localization.Number (Summary.Diagnostics_Count_If_Available)));
      end if;

      if Summary.Stdout_Truncated or else Summary.Stderr_Truncated then
         Append_Part (Localization.Text ("ui.build_command.output_truncated"));
      end if;

      if Summary.Timed_Out then
         Append_Part (Localization.Text ("ui.timed_out"));
      elsif Summary.Cancelled then
         Append_Part (Localization.Text ("ui.cancelled"));
      end if;

      return To_String (Result);
   end Summary_Row_Label;

   function Render_Snapshot
     (Summary : Latest_Build_Result_Summary)
      return Latest_Build_Result_Render_Snapshot
   is
   begin
      if not Summary.Has_Result then
         return (others => <>);
      end if;

      return
        (Latest_Build_Result_Visible => True,
         Latest_Build_Result_Command_Label =>
           To_Unbounded_String (Command_Label (Summary)),
         Latest_Build_Result_Status_Label =>
           To_Unbounded_String (Status_Label (Summary)),
         Latest_Build_Result_Tool_Label =>
           To_Unbounded_String (Tool_Label (Summary)),
         Latest_Build_Result_Request_Mode_Label =>
           To_Unbounded_String (Request_Mode_Label (Summary)),
         Latest_Build_Result_Runner_Status_Label =>
           Summary.Runner_Status_Label,
         Latest_Build_Result_Working_Context_Label =>
           To_Unbounded_String (Working_Context_Label (Summary)),
         Latest_Build_Result_Duration_Label =>
           To_Unbounded_String (Duration_Label (Summary)),
         Latest_Build_Result_Exit_Code_Label =>
           To_Unbounded_String (Exit_Code_Label (Summary)),
         Latest_Build_Result_Timeout_Label =>
           To_Unbounded_String (Timeout_Label (Summary)),
         Latest_Build_Result_Cancellation_Label =>
           To_Unbounded_String (Cancellation_Label (Summary)),
         Latest_Build_Result_Truncation_Label =>
           To_Unbounded_String (Truncation_Label (Summary)),
         Latest_Build_Result_Partial_Output_Label =>
           To_Unbounded_String (Partial_Output_Label (Summary)),
         Latest_Build_Result_Diagnostics_Label =>
           To_Unbounded_String (Diagnostics_Label (Summary)),
         Latest_Build_Result_Error_Count_Label =>
           To_Unbounded_String (Diagnostics_Error_Count_Label (Summary)),
         Latest_Build_Result_Warning_Count_Label =>
           To_Unbounded_String (Diagnostics_Warning_Count_Label (Summary)),
         Latest_Build_Result_Primary_Message_Label =>
           Summary.Primary_Message,
         Latest_Build_Result_Summary_Row_Label =>
           To_Unbounded_String (Summary_Row_Label (Summary)));
   end Render_Snapshot;

   function Has_Process_Handle_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Process_Handle_Field;

   function Has_Cancellation_Token_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Cancellation_Token_Field;

   function Has_Rerun_Request_Payload_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Rerun_Request_Payload_Field;

   function Has_Diagnostics_Rows_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Diagnostics_Rows_Field;

   function Has_Unbounded_Output_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Unbounded_Output_Field;

   function Has_Build_History_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Build_History_Field;

   function Has_Consent_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Consent_Field;

   function Has_Full_Stdout_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Full_Stdout_Field;

   function Has_Full_Stderr_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Full_Stderr_Field;

   function Has_Diagnostics_Table_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Diagnostics_Table_Field;

   function Has_Runner_UI_Result_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Runner_UI_Result_Field;

   function Has_Persistence_Field
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Has_Persistence_Field;

   function Summary_Can_Be_Converted_To_Public_Build_Request
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return False;
   end Summary_Can_Be_Converted_To_Public_Build_Request;

   function Assert_Latest_Build_Result_Summary_Owned_By_Executor
     (Summary : Latest_Build_Result_Summary) return Boolean is
      pragma Unreferenced (Summary);
   begin
      return True;
   end Assert_Latest_Build_Result_Summary_Owned_By_Executor;

   function Assert_Latest_Build_Result_Summary_Shape_Canonical
     (Summary : Latest_Build_Result_Summary) return Boolean
   is
      Canonical : constant Latest_Build_Result_Summary :=
        Canonicalize_Latest_Build_Result_Summary (Summary);
   begin
      return Canonical.Has_Result = Summary.Has_Result
        and then Canonical.Kind = Summary.Kind
        and then Canonical.Has_Exit_Code = Summary.Has_Exit_Code
        and then Canonical.Exit_Code_If_Available = Summary.Exit_Code_If_Available
        and then Canonical.Has_Diagnostics_Count = Summary.Has_Diagnostics_Count
        and then Canonical.Diagnostics_Count_If_Available =
          Summary.Diagnostics_Count_If_Available
        and then Canonical.Has_Duration = Summary.Has_Duration
        and then Canonical.Duration_Milliseconds = Summary.Duration_Milliseconds
        and then Canonical.Output_Partial = Summary.Output_Partial;
   end Assert_Latest_Build_Result_Summary_Shape_Canonical;

   function Assert_Latest_Build_Result_Summary_Replace_Only
     (Before : Latest_Build_Result_Summary;
      After  : Latest_Build_Result_Summary) return Boolean
   is
      Replaced : constant Latest_Build_Result_Summary :=
        Replace_Latest_Build_Result_Summary (Before, After);
      Canonical_After : constant Latest_Build_Result_Summary :=
        Canonicalize_Latest_Build_Result_Summary (After);
   begin
      return Replaced.Has_Result = Canonical_After.Has_Result
        and then Replaced.Kind = Canonical_After.Kind
        and then Replaced.Tool_Kind = Canonical_After.Tool_Kind
        and then Replaced.Request_Mode = Canonical_After.Request_Mode
        and then Replaced.Has_Exit_Code = Canonical_After.Has_Exit_Code
        and then Replaced.Exit_Code_If_Available =
          Canonical_After.Exit_Code_If_Available
        and then Replaced.Timed_Out = Canonical_After.Timed_Out
        and then Replaced.Cancelled = Canonical_After.Cancelled
        and then Replaced.Stdout_Truncated = Canonical_After.Stdout_Truncated
        and then Replaced.Stderr_Truncated = Canonical_After.Stderr_Truncated
        and then Replaced.Has_Diagnostics_Count =
          Canonical_After.Has_Diagnostics_Count
        and then Replaced.Diagnostics_Count_If_Available =
          Canonical_After.Diagnostics_Count_If_Available;
   end Assert_Latest_Build_Result_Summary_Replace_Only;

   function Assert_Latest_Build_Result_Summary_Not_Rerun_State
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Rerun_Request_Payload_Field (Summary)
        and then not Has_Consent_Field (Summary)
        and then not Summary_Can_Be_Converted_To_Public_Build_Request (Summary);
   end Assert_Latest_Build_Result_Summary_Not_Rerun_State;

   function Assert_Latest_Build_Result_Summary_Not_Diagnostics_Owner
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Diagnostics_Rows_Field (Summary)
        and then not Has_Diagnostics_Table_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Not_Diagnostics_Owner;

   function Assert_Latest_Build_Result_Summary_Not_Output_Log
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Full_Stdout_Field (Summary)
        and then not Has_Full_Stderr_Field (Summary)
        and then not Has_Unbounded_Output_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Not_Output_Log;

   function Assert_Latest_Build_Result_Summary_Render_Cleanup
     (Summary : Latest_Build_Result_Summary) return Boolean is
      Snapshot : constant Latest_Build_Result_Render_Snapshot :=
        Render_Snapshot (Summary);
      pragma Unreferenced (Snapshot);
   begin
      return Assert_Latest_Build_Result_Summary_Shape_Canonical (Summary)
        and then not Has_Runner_UI_Result_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Render_Cleanup;

   function Assert_Latest_Build_Result_Summary_Persistence_Excluded
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Persistence_Field (Summary)
        and then not Has_Build_History_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Persistence_Excluded;

   function Assert_Summary_Is_Transient_Projection
     (Summary : Latest_Build_Result_Summary) return Boolean
   is
   begin
      return Assert_Latest_Build_Result_Summary_Shape_Canonical (Summary)
        and then not Has_Process_Handle_Field (Summary)
        and then not Has_Cancellation_Token_Field (Summary)
        and then Assert_Latest_Build_Result_Summary_Not_Rerun_State (Summary)
        and then Assert_Latest_Build_Result_Summary_Not_Diagnostics_Owner (Summary)
        and then Assert_Latest_Build_Result_Summary_Not_Output_Log (Summary)
        and then Assert_Latest_Build_Result_Summary_Persistence_Excluded (Summary);
   end Assert_Summary_Is_Transient_Projection;

   function Assert_Public_Build_Result_Surface_Canonical_Coherent
     (Summary : Latest_Build_Result_Summary) return Boolean
   is
   begin
      return Assert_Latest_Build_Result_Summary_Owned_By_Executor (Summary)
        and then Assert_Summary_Is_Transient_Projection (Summary)
        and then Assert_Latest_Build_Result_Summary_Render_Cleanup (Summary);
   end Assert_Public_Build_Result_Surface_Canonical_Coherent;


   function Assert_Latest_Build_Result_Summary_Final_Ownership_Frozen
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Owned_By_Executor (Summary)
        and then not Has_Runner_UI_Result_Field (Summary)
        and then not Has_Persistence_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Ownership_Frozen;

   function Assert_Latest_Build_Result_Summary_Final_Shape_Frozen
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Shape_Canonical (Summary)
        and then not Has_Process_Handle_Field (Summary)
        and then not Has_Cancellation_Token_Field (Summary)
        and then not Has_Rerun_Request_Payload_Field (Summary)
        and then not Has_Consent_Field (Summary)
        and then not Has_Full_Stdout_Field (Summary)
        and then not Has_Full_Stderr_Field (Summary)
        and then not Has_Unbounded_Output_Field (Summary)
        and then not Has_Diagnostics_Rows_Field (Summary)
        and then not Has_Diagnostics_Table_Field (Summary)
        and then not Has_Build_History_Field (Summary)
        and then not Has_Persistence_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Shape_Frozen;

   function Assert_Latest_Build_Result_Summary_Final_Mapping_Frozen
     (Summary : Latest_Build_Result_Summary) return Boolean
   is
      Diagnostics_Count_Allowed : constant Boolean :=
        (if Summary.Diagnostics_Ingestion_Status in
            Diagnostics_Ingestion_Succeeded | Diagnostics_Ingestion_Parse_Partial
         then Summary.Has_Diagnostics_Count
              and then Summary.Diagnostics_Count_If_Available > 0
         elsif Summary.Diagnostics_Ingestion_Status = Diagnostics_Ingestion_No_Diagnostics
         then Summary.Has_Diagnostics_Count
              and then Summary.Diagnostics_Count_If_Available = 0
         else (not Summary.Has_Diagnostics_Count)
              and then Summary.Diagnostics_Count_If_Available = 0);
   begin
      if not Assert_Latest_Build_Result_Summary_Final_Shape_Frozen (Summary) then
         return False;
      end if;

      if not Summary.Has_Result then
         return Summary.Kind = Build_Result_Summary_None
           and then not Summary.Has_Exit_Code
           and then not Summary.Timed_Out
           and then not Summary.Cancelled
           and then not Summary.Cancellation_Unsupported
           and then not Summary.Output_Partial
           and then Diagnostics_Count_Allowed;
      end if;

      if not Diagnostics_Count_Allowed then
         return False;
      end if;

      case Summary.Kind is
         when Build_Result_Summary_None =>
            return False;
         when Build_Result_Summary_Succeeded =>
            return not Summary.Timed_Out
              and then not Summary.Cancelled
              and then not Summary.Cancellation_Unsupported;
         when Build_Result_Summary_Failed =>
            return not Summary.Timed_Out
              and then not Summary.Cancelled
              and then not Summary.Cancellation_Unsupported;
         when Build_Result_Summary_Unavailable =>
            return not Summary.Timed_Out
              and then not Summary.Cancelled
              and then not Summary.Stdout_Truncated
              and then not Summary.Stderr_Truncated
              and then not Summary.Output_Partial;
         when Build_Result_Summary_Timed_Out =>
            return Summary.Timed_Out and then not Summary.Cancelled;
         when Build_Result_Summary_Cancelled =>
            return Summary.Cancelled and then not Summary.Timed_Out;
         when Build_Result_Summary_Output_Truncated =>
            return (Summary.Stdout_Truncated or else Summary.Stderr_Truncated);
      end case;
   end Assert_Latest_Build_Result_Summary_Final_Mapping_Frozen;

   function Assert_Latest_Build_Result_Summary_Final_Replace_Only_Frozen
     (Before : Latest_Build_Result_Summary;
      After  : Latest_Build_Result_Summary) return Boolean
   is
      Replaced : constant Latest_Build_Result_Summary :=
        Replace_Latest_Build_Result_Summary (Before, After);
   begin
      return Assert_Latest_Build_Result_Summary_Replace_Only (Before, After)
        and then Assert_Latest_Build_Result_Summary_Final_Mapping_Frozen (Replaced)
        and then not Has_Build_History_Field (Replaced);
   end Assert_Latest_Build_Result_Summary_Final_Replace_Only_Frozen;

   function Assert_Latest_Build_Result_Summary_Final_No_History
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Build_History_Field (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Shape_Frozen (Summary);
   end Assert_Latest_Build_Result_Summary_Final_No_History;

   function Assert_Latest_Build_Result_Summary_Final_Not_Rerun_State
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Not_Rerun_State (Summary)
        and then not Summary_Can_Be_Converted_To_Public_Build_Request (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Not_Rerun_State;

   function Assert_Latest_Build_Result_Summary_Final_Not_Process_Control
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return not Has_Process_Handle_Field (Summary)
        and then not Has_Cancellation_Token_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Not_Process_Control;

   function Assert_Latest_Build_Result_Summary_Final_Not_Output_Log
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Not_Output_Log (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Not_Output_Log;

   function Assert_Latest_Build_Result_Summary_Final_Not_Diagnostics_Owner
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Not_Diagnostics_Owner (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Not_Diagnostics_Owner;

   function Assert_Latest_Build_Result_Summary_Final_Render_Boundary
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Render_Cleanup (Summary)
        and then not Has_Runner_UI_Result_Field (Summary)
        and then not Has_Rerun_Request_Payload_Field (Summary)
        and then not Has_Diagnostics_Rows_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Render_Boundary;

   function Assert_Latest_Build_Result_Summary_Final_Persistence_Excluded
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Latest_Build_Result_Summary_Persistence_Excluded (Summary)
        and then not Has_Persistence_Field (Summary);
   end Assert_Latest_Build_Result_Summary_Final_Persistence_Excluded;

   function Assert_Public_Build_Result_Surface_Final_Freeze_Coherent
     (Summary : Latest_Build_Result_Summary) return Boolean is
   begin
      return Assert_Public_Build_Result_Surface_Canonical_Coherent (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Ownership_Frozen (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Shape_Frozen (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Mapping_Frozen (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_No_History (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Not_Rerun_State (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Not_Process_Control (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Not_Output_Log (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Not_Diagnostics_Owner (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Render_Boundary (Summary)
        and then Assert_Latest_Build_Result_Summary_Final_Persistence_Excluded (Summary);
   end Assert_Public_Build_Result_Surface_Final_Freeze_Coherent;

   function Assert_Latest_Build_Result_Summary_Useful_For_Build_UI
     (Summary : Latest_Build_Result_Summary) return Boolean
   is
      Snapshot : constant Latest_Build_Result_Render_Snapshot :=
        Render_Snapshot (Summary);
   begin
      if not Summary.Has_Result then
         return not Snapshot.Latest_Build_Result_Visible
           and then Assert_Public_Build_Result_Surface_Final_Freeze_Coherent
             (Summary);
      end if;

      return Snapshot.Latest_Build_Result_Visible
        and then Length (Snapshot.Latest_Build_Result_Status_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Runner_Status_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Exit_Code_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Timeout_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Cancellation_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Truncation_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Partial_Output_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Diagnostics_Label) > 0
        and then Length (Snapshot.Latest_Build_Result_Primary_Message_Label) > 0
        and then Assert_Public_Build_Result_Surface_Final_Freeze_Coherent
          (Summary);
   end Assert_Latest_Build_Result_Summary_Useful_For_Build_UI;

end Editor.Build_Result_Summary;
