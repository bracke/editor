with Editor.Command_Ids; use Editor.Command_Ids;
with Ada.Containers;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Build_Working_Context;
with Editor.Build_Candidates;
with Editor.Build_Result_Summary;
with Editor.Build_Output_Details;
with Editor.Commands.Name_Metadata;
with Editor.External_Producers;
with Editor.External_Producers.Build_Types;
with Editor.Localization;

package body Editor.Build_UI is

   use type Ada.Containers.Count_Type;
   use type Editor.Build_Candidates.Build_Candidate_Validation_Status;
   use type Editor.Build_Working_Context.Build_Working_Context_Validation_Status;
   use type Editor.Command_Ids.Command_Id;

   function Trimmed (Text : Unbounded_String) return String is
   begin
      return Ada.Strings.Fixed.Trim (To_String (Text), Ada.Strings.Both);
   end Trimmed;

   function Contains_Control (Text : String) return Boolean is
   begin
      for C of Text loop
         if Character'Pos (C) < 32 or else Character'Pos (C) = 127 then
            return True;
         end if;
      end loop;
      return False;
   end Contains_Control;

   function Contains_Shell_Meta (Text : String) return Boolean is
      Shell_Meta : constant String := "|&;<>()`$\\" & Character'Val (10) & Character'Val (13);
   begin
      for C of Text loop
         for M of Shell_Meta loop
            if C = M then
               return True;
            end if;
         end loop;
      end loop;
      return False;
   end Contains_Shell_Meta;

   procedure Invalidate_Consent
     (State : in out Public_Build_UI_State)
   is
   begin
      State.Consent_Acknowledged := False;
      State.Consent_Request_Identity := Null_Unbounded_String;
      State.Pending_Public_Build_Request := False;
   end Invalidate_Consent;

   procedure Clear_Candidate_Application
     (State   : in out Public_Build_UI_State;
      Message : String := Localization.Text ("ui.no_build_candidate_selected"))
   is
   begin
      State.Selected_Build_Candidate_Id := Null_Unbounded_String;
      State.Selected_Build_Candidate_Status :=
        Editor.Build_Candidates.Build_Candidate_Unavailable;
      State.Candidate_Applied_To_Request := False;
      State.Candidate_Request_Preview := Null_Unbounded_String;
      State.Candidate_Selection_Message := To_Unbounded_String (Message);
      State.Selected_Candidate_Stale := False;
      State.Selected_Build_Tool := Build_UI_No_Tool;
      State.Structured_Arguments := Empty_Arguments;
      State.Selected_Working_Context := Editor.Build_Working_Context.None;
      State.Build_Target_Label := Null_Unbounded_String;
      State.Selected_Build_Mode := Build_UI_Build_Mode_Default;
      State.Output_Capture_Limit := Build_UI_Output_Capture_Normal;
      State.Option_Verbose_Output := False;
      State.Option_Keep_Going := False;
      State.Option_Warnings_As_Errors := False;
      State.Option_Force_Rebuild := False;
   end Clear_Candidate_Application;

   function Arguments_Are_Structured_And_Safe
     (Arguments : Build_UI_Argument_Vector) return Boolean
   is
   begin
      for Arg of Arguments loop
         declare
            S : constant String := To_String (Arg);
            T : constant String := Ada.Strings.Fixed.Trim (S, Ada.Strings.Both);
         begin
            if S'Length = 0 or else T'Length = 0 then
               return False;
            elsif Contains_Control (S) or else Contains_Shell_Meta (S) then
               return False;
            end if;
         end;
      end loop;
      return True;
   end Arguments_Are_Structured_And_Safe;

   procedure Sync_Working_Context_Projection
     (State : in out Public_Build_UI_State)
   is
      Status : constant Editor.Build_Working_Context.Build_Working_Context_Validation_Status :=
        Editor.Build_Working_Context.Validate_Build_Working_Context
          (State.Selected_Working_Context);
   begin
      State.Working_Context_Status := Status;
      State.Working_Context_Message := To_Unbounded_String
        (Editor.Build_Working_Context.Build_Working_Context_Message (Status));
      State.Build_Working_Context_Label := To_Unbounded_String
        (Editor.Build_Working_Context.Build_Working_Context_Display_Label
           (State.Selected_Working_Context));
      State.Working_Context_Canonical_Path_If_Available :=
        State.Selected_Working_Context.Canonical_Path_If_Available;
   end Sync_Working_Context_Projection;

   function Current_Request_Identity
     (State : Public_Build_UI_State) return String
   is
      Result : Unbounded_String := To_Unbounded_String
        (Public_Build_Tool_Selection'Image (State.Selected_Build_Tool) & "|");
   begin
      Append (Result, To_String (State.Build_Target_Label));
      Append (Result, "|");
      Append (Result, Editor.Build_Working_Context.Request_Identity_Token
        (State.Selected_Working_Context));
      Append (Result, "|");
      Append (Result, Build_UI_Build_Mode'Image (State.Selected_Build_Mode));
      Append (Result, "|");
      Append (Result, Boolean'Image (State.Show_Diagnostics_On_Result));
      Append (Result, "|");
      Append (Result, Build_UI_Output_Capture_Limit'Image (State.Output_Capture_Limit));
      Append (Result, "|");
      Append (Result, Boolean'Image (State.Option_Verbose_Output));
      Append (Result, Boolean'Image (State.Option_Keep_Going));
      Append (Result, Boolean'Image (State.Option_Warnings_As_Errors));
      Append (Result, Boolean'Image (State.Option_Force_Rebuild));
      Append (Result, "|");
      Append (Result, To_String (State.Selected_Build_Candidate_Id));
      Append (Result, "|");
      for Arg of State.Structured_Arguments loop
         Append (Result, "[");
         Append (Result, To_String (Arg));
         Append (Result, "]");
      end loop;
      return To_String (Result);
   end Current_Request_Identity;

   procedure Refresh_Validation (State : in out Public_Build_UI_State) is
      Status : constant Public_Build_UI_Validation_Status :=
        Validate_Build_UI_State (State);
   begin
      Sync_Working_Context_Projection (State);
      State.Validation_Status := Status;
      State.Validation_Message := To_Unbounded_String (Validation_Message (Status));
   end Refresh_Validation;

   function Empty_Arguments return Build_UI_Argument_Vector is
   begin
      return Build_UI_Argument_Vectors.Empty_Vector;
   end Empty_Arguments;

   procedure Append_Argument
     (Arguments : in out Build_UI_Argument_Vector;
      Value     : String)
   is
   begin
      Arguments.Append (To_Unbounded_String (Value));
   end Append_Argument;

   function Argument_Count (Arguments : Build_UI_Argument_Vector) return Natural is
   begin
      return Natural (Arguments.Length);
   end Argument_Count;

   function Empty_State return Public_Build_UI_State is
   begin
      return (others => <>);
   end Empty_State;

   procedure Show (State : in out Public_Build_UI_State) is
   begin
      State.Build_UI_Visible := True;
      Refresh_Validation (State);
   end Show;

   procedure Focus (State : in out Public_Build_UI_State) is
   begin
      State.Build_UI_Visible := True;
      State.Build_UI_Focused := True;
      Refresh_Validation (State);
   end Focus;

   procedure Hide (State : in out Public_Build_UI_State) is
   begin
      State.Build_UI_Visible := False;
      State.Build_UI_Focused := False;
      State.Pending_Public_Build_Request := False;
      Refresh_Validation (State);
   end Hide;

   procedure Select_Tool
     (State : in out Public_Build_UI_State;
      Tool  : Public_Build_Tool_Selection)
   is
   begin
      if State.Selected_Build_Tool /= Tool then
         Invalidate_Consent (State);
         Clear_Candidate_Application (State);
      end if;
      State.Selected_Build_Tool := Tool;
      Refresh_Validation (State);
   end Select_Tool;

   procedure Set_Target_Label
     (State : in out Public_Build_UI_State;
      Label : String)
   is
   begin
      if To_String (State.Build_Target_Label) /= Label then
         Invalidate_Consent (State);
         Clear_Candidate_Application (State);
      end if;
      State.Build_Target_Label := To_Unbounded_String (Label);
      Refresh_Validation (State);
   end Set_Target_Label;

   procedure Select_Working_Context
     (State   : in out Public_Build_UI_State;
      Context : Editor.Build_Working_Context.Build_Working_Context_Record)
   is
      Changed : constant Boolean :=
        Editor.Build_Working_Context.Request_Identity_Token
           (State.Selected_Working_Context) /=
         Editor.Build_Working_Context.Request_Identity_Token (Context);
   begin
      if Changed then
         Invalidate_Consent (State);
         if State.Candidate_Applied_To_Request then
            Clear_Candidate_Application
              (State, Localization.Text ("ui.no_build_candidate_selected_after_working_context_change"));
         end if;
      end if;
      State.Selected_Working_Context := Context;
      Sync_Working_Context_Projection (State);
      Refresh_Validation (State);
   end Select_Working_Context;

   procedure Set_Working_Context_Label
     (State : in out Public_Build_UI_State;
      Label : String)
   is
   begin
      Select_Working_Context
        (State, Editor.Build_Working_Context.Context_From_Explicit_Token (Label));
   end Set_Working_Context_Label;

   procedure Set_Structured_Arguments
     (State     : in out Public_Build_UI_State;
      Arguments : Build_UI_Argument_Vector)
   is
   begin
      Invalidate_Consent (State);
      Clear_Candidate_Application
        (State, Localization.Text ("ui.no_build_candidate_selected_after_manual_argv_edit"));
      State.Structured_Arguments := Arguments;
      Refresh_Validation (State);
   end Set_Structured_Arguments;

   procedure Set_Show_Diagnostics_On_Result
     (State : in out Public_Build_UI_State;
      Value : Boolean)
   is
   begin
      if State.Show_Diagnostics_On_Result /= Value then
         Invalidate_Consent (State);
      end if;
      State.Show_Diagnostics_On_Result := Value;
      if State.Candidate_Applied_To_Request then
         State.Candidate_Request_Preview := To_Unbounded_String
           (Build_Candidate_Request_Preview (State));
      end if;
      Refresh_Validation (State);
   end Set_Show_Diagnostics_On_Result;

   function Tool_From_Candidate
     (Tool : Editor.External_Producers.Build_Types.Build_Tool_Kind)
      return Public_Build_Tool_Selection
   is
   begin
      case Tool is
         when Editor.External_Producers.Build_Types.GPRbuild_Tool =>
            return Build_UI_GPRbuild;
         when Editor.External_Producers.Build_Types.Alire_Build_Tool =>
            return Build_UI_Alire;
         when Editor.External_Producers.Build_Types.Custom_Build_Tool =>
            return Build_UI_Custom_Disallowed_For_Now;
         when Editor.External_Producers.Build_Types.No_Build_Tool =>
            return Build_UI_No_Tool;
      end case;
   end Tool_From_Candidate;


   function Build_Mode_Label (Mode : Build_UI_Build_Mode) return String is
   begin
      case Mode is
         when Build_UI_Build_Mode_Default => return Localization.Text ("ui.build_ui.mode_default");
         when Build_UI_Build_Mode_Debug => return Localization.Text ("ui.build_ui.mode_debug");
         when Build_UI_Build_Mode_Release => return Localization.Text ("ui.build_ui.mode_release");
         when Build_UI_Build_Mode_Validation => return Localization.Text ("ui.build_ui.mode_validation");
      end case;
   end Build_Mode_Label;

   function Output_Capture_Limit_Bytes
     (Limit : Build_UI_Output_Capture_Limit) return Natural
   is
   begin
      case Limit is
         when Build_UI_Output_Capture_Small =>
            return 65_536;
         when Build_UI_Output_Capture_Normal =>
            return 262_144;
         when Build_UI_Output_Capture_Large =>
            return 1_048_576;
      end case;
   end Output_Capture_Limit_Bytes;

   function Output_Capture_Limit_Label
     (Limit : Build_UI_Output_Capture_Limit) return String
   is
   begin
      case Limit is
         when Build_UI_Output_Capture_Small =>
            return Localization.Text ("ui.build_ui.output_capture_small");
         when Build_UI_Output_Capture_Normal =>
            return Localization.Text ("ui.build_ui.output_capture_normal");
         when Build_UI_Output_Capture_Large =>
            return Localization.Text ("ui.build_ui.output_capture_large");
      end case;
   end Output_Capture_Limit_Label;

   function Mode_Supported_For_Request
     (State : Public_Build_UI_State;
      Mode  : Build_UI_Build_Mode) return Boolean
   is
   begin
      --  Non-default build profiles are implemented only for selected
      --  tool-backed candidates with fixed, structured argv mappings.  GPRbuild
      --  uses compiler switches; Alire uses root-crate profile switches on
      --  ``alr build``.
      return Mode = Build_UI_Build_Mode_Default
        or else ((State.Selected_Build_Tool = Build_UI_GPRbuild
                  or else State.Selected_Build_Tool = Build_UI_Alire)
                 and then State.Candidate_Applied_To_Request);
   end Mode_Supported_For_Request;

   function Gpr_Flags_Supported_For_Request
     (State : Public_Build_UI_State) return Boolean
   is
   begin
      return State.Selected_Build_Tool = Build_UI_GPRbuild
        and then State.Candidate_Applied_To_Request;
   end Gpr_Flags_Supported_For_Request;

   function Option_Rows
     (State : Public_Build_UI_State) return Build_UI_Request_Option_Row_Vector
   is
      Rows : Build_UI_Request_Option_Row_Vector :=
        Build_UI_Request_Option_Row_Vectors.Empty_Vector;
      Flags_Supported : constant Boolean := Gpr_Flags_Supported_For_Request (State);
      Unsupported_Flags : constant Unbounded_String := To_Unbounded_String
        (Localization.Text ("ui.fixed_flag_toggles_are_supported_only_for_selected_gpr_c"));
   begin
      Rows.Append
        (Build_UI_Request_Option_Row'
          (Option_Name => To_Unbounded_String ("build.mode"),
          Option_Label => To_Unbounded_String (Build_Mode_Label (State.Selected_Build_Mode)),
          Enabled => True,
          Supported => Mode_Supported_For_Request (State, State.Selected_Build_Mode),
          Disabled_Reason =>
            (if Mode_Supported_For_Request (State, State.Selected_Build_Mode) then
                Null_Unbounded_String
             else
                To_Unbounded_String (
                  Localization.Text ("ui.non_default_build_modes_require_a_selected_gprbuild_or_a")))));
      Rows.Append
        (Build_UI_Request_Option_Row'
          (Option_Name => To_Unbounded_String ("build.diagnostics-ingestion.enabled"),
          Option_Label => To_Unbounded_String
            ((if State.Show_Diagnostics_On_Result then
                Localization.Text ("ui.diagnostics_ingestion_enabled")
              else
                Localization.Text ("ui.diagnostics_ingestion_disabled"))),
          Enabled => State.Show_Diagnostics_On_Result,
          Supported => True,
          Disabled_Reason => Null_Unbounded_String));
      Rows.Append
        (Build_UI_Request_Option_Row'
          (Option_Name => To_Unbounded_String ("build.output-capture.limit"),
          Option_Label => To_Unbounded_String
            (Output_Capture_Limit_Label (State.Output_Capture_Limit)),
          Enabled => True,
          Supported => True,
          Disabled_Reason => Null_Unbounded_String));
      Rows.Append
        (Build_UI_Request_Option_Row'
          (Option_Name => To_Unbounded_String ("build.flag.verbose"),
          Option_Label => To_Unbounded_String (Localization.Text ("ui.verbose_output")),
          Enabled => State.Option_Verbose_Output,
          Supported => Flags_Supported,
          Disabled_Reason => (if Flags_Supported then Null_Unbounded_String else Unsupported_Flags)));
      Rows.Append
        (Build_UI_Request_Option_Row'
          (Option_Name => To_Unbounded_String ("build.flag.keep-going"),
          Option_Label => To_Unbounded_String (Localization.Text ("ui.keep_going")),
          Enabled => State.Option_Keep_Going,
          Supported => Flags_Supported,
          Disabled_Reason => (if Flags_Supported then Null_Unbounded_String else Unsupported_Flags)));
      return Rows;
   end Option_Rows;


   procedure Set_Fixed_Argument
     (Arguments : in out Build_UI_Argument_Vector;
      Token     : String;
      Enabled   : Boolean)
   is
      Found_Index : Natural := 0;
   begin
      for I in Arguments.First_Index .. Arguments.Last_Index loop
         if To_String (Arguments.Element (I)) = Token then
            Found_Index := I;
         end if;
      end loop;

      if Enabled and then Found_Index = 0 then
         Arguments.Append (To_Unbounded_String (Token));
      elsif (not Enabled) and then Found_Index /= 0 then
         Arguments.Delete (Found_Index);
      end if;
   exception
      when Constraint_Error =>
         if Enabled then
            Arguments.Append (To_Unbounded_String (Token));
         end if;
   end Set_Fixed_Argument;

   procedure Strip_Build_Mode_Arguments
     (Arguments : in out Build_UI_Argument_Vector)
   is
   begin
      Set_Fixed_Argument (Arguments, "-g", False);
      Set_Fixed_Argument (Arguments, "-O2", False);
      Set_Fixed_Argument (Arguments, "-gnatp", False);
      Set_Fixed_Argument (Arguments, "-gnata", False);
      Set_Fixed_Argument (Arguments, "-gnatwa", False);
      Set_Fixed_Argument (Arguments, "--development", False);
      Set_Fixed_Argument (Arguments, "--release", False);
      Set_Fixed_Argument (Arguments, "--validation", False);
   end Strip_Build_Mode_Arguments;

   procedure Apply_Build_Mode_Arguments
     (State : in out Public_Build_UI_State)
   is
   begin
      Strip_Build_Mode_Arguments (State.Structured_Arguments);

      if not Mode_Supported_For_Request (State, State.Selected_Build_Mode) then
         return;
      end if;

      case State.Selected_Build_Tool is
         when Build_UI_GPRbuild =>
            case State.Selected_Build_Mode is
               when Build_UI_Build_Mode_Default =>
                  null;
               when Build_UI_Build_Mode_Debug =>
                  Set_Fixed_Argument (State.Structured_Arguments, "-g", True);
               when Build_UI_Build_Mode_Release =>
                  Set_Fixed_Argument (State.Structured_Arguments, "-O2", True);
                  Set_Fixed_Argument (State.Structured_Arguments, "-gnatp", True);
               when Build_UI_Build_Mode_Validation =>
                  Set_Fixed_Argument (State.Structured_Arguments, "-gnata", True);
                  Set_Fixed_Argument (State.Structured_Arguments, "-gnatwa", True);
            end case;

         when Build_UI_Alire =>
            case State.Selected_Build_Mode is
               when Build_UI_Build_Mode_Default =>
                  null;
               when Build_UI_Build_Mode_Debug =>
                  Set_Fixed_Argument (State.Structured_Arguments, "--development", True);
               when Build_UI_Build_Mode_Release =>
                  Set_Fixed_Argument (State.Structured_Arguments, "--release", True);
               when Build_UI_Build_Mode_Validation =>
                  Set_Fixed_Argument (State.Structured_Arguments, "--validation", True);
            end case;

         when Build_UI_No_Tool | Build_UI_Custom_Disallowed_For_Now =>
            null;
      end case;
   end Apply_Build_Mode_Arguments;

   function Convert_Candidate_Arguments
     (Arguments : Editor.Build_Candidates.Build_Candidate_Argument_Vector)
      return Build_UI_Argument_Vector
   is
      Result : Build_UI_Argument_Vector := Empty_Arguments;
   begin
      for Arg of Arguments loop
         Result.Append (Arg);
      end loop;
      return Result;
   end Convert_Candidate_Arguments;

   procedure Set_Build_Candidates
     (State      : in out Public_Build_UI_State;
      Candidates : Editor.Build_Candidates.Build_Candidate_Vector;
      Message    : String := "")
   is
   begin
      State.Build_Candidates := Candidates;
      Clear_Candidate_Application (State, Localization.Text ("ui.no_build_candidate_selected"));
      Invalidate_Consent (State);
      State.Candidate_Discovery_Message := To_Unbounded_String (Message);
      Refresh_Validation (State);
   end Set_Build_Candidates;

   function Build_Candidate_Request_Preview
     (State : Public_Build_UI_State) return String
   is
      Result : Unbounded_String := To_Unbounded_String ("tool=");
   begin
      Append (Result, Public_Build_Tool_Selection'Image (State.Selected_Build_Tool));
      Append (Result, "; argv=");
      for Arg of State.Structured_Arguments loop
         Append (Result, "[");
         Append (Result, To_String (Arg));
         Append (Result, "]");
      end loop;
      Append (Result, "; working-context=");
      Append (Result, Editor.Build_Working_Context.Build_Working_Context_Display_Label
        (State.Selected_Working_Context));
      if To_String (State.Selected_Build_Candidate_Id)'Length > 0 then
         Append (Result, "; candidate-label=");
         Append (Result, To_String (State.Build_Target_Label));
      end if;
      Append (Result, "; mode=");
      --  The preview is a token line: its words in English whatever the locale.
      Append (Result, Localization.English_Of (Build_Mode_Label (State.Selected_Build_Mode)));
      Append (Result, "; diagnostics=");
      Append (Result, Boolean'Image (State.Show_Diagnostics_On_Result));
      Append (Result, "; output-limit=");
      Append (Result, Localization.English_Of (Output_Capture_Limit_Label (State.Output_Capture_Limit)));
      Append (Result, "; flags=");
      if State.Option_Verbose_Output then
         Append (Result, "[verbose]");
      end if;
      if State.Option_Keep_Going then
         Append (Result, "[keep-going]");
      end if;
      --  The request preview shows only fixed, structured tokens owned by the
      --  build UI.  Build modes, verbose output, and keep-going are represented
      --  as explicit argv tokens; warning/error and force-rebuild toggles remain
      --  inert until a safe fixed-token mapping is added for them.
      Append (Result, "; policy=bounded-non-shell-executor");
      return To_String (Result);
   end Build_Candidate_Request_Preview;

   procedure Apply_Build_Candidate_To_UI_State
     (State     : in out Public_Build_UI_State;
      Candidate : Editor.Build_Candidates.Build_Candidate_Record)
   is
      Status : constant Editor.Build_Candidates.Build_Candidate_Validation_Status :=
        Editor.Build_Candidates.Validate_Candidate (Candidate);
   begin
      Invalidate_Consent (State);
      State.Selected_Build_Candidate_Status := Status;

      if Status /= Editor.Build_Candidates.Build_Candidate_Valid then
         Clear_Candidate_Application (State, Localization.Text ("ui.build_candidate_rejected"));
         State.Selected_Build_Candidate_Status := Status;
         Refresh_Validation (State);
         return;
      end if;

      State.Selected_Build_Candidate_Id := Candidate.Candidate_Id;
      State.Selected_Build_Tool := Tool_From_Candidate (Candidate.Tool_Kind);
      State.Structured_Arguments :=
        Convert_Candidate_Arguments (Candidate.Structured_Arguments);
      State.Selected_Build_Mode := Build_UI_Build_Mode_Default;
      State.Output_Capture_Limit := Build_UI_Output_Capture_Normal;
      State.Option_Verbose_Output := False;
      State.Option_Keep_Going := False;
      State.Option_Warnings_As_Errors := False;
      State.Option_Force_Rebuild := False;
      State.Selected_Working_Context := Candidate.Working_Context;
      State.Build_Target_Label := Candidate.Display_Label;
      State.Candidate_Applied_To_Request := True;
      State.Candidate_Selection_Message := To_Unbounded_String
        (Localization.Text ("ui.build_candidate_applied_to_transient_request_consent_mis"));
      Sync_Working_Context_Projection (State);
      State.Candidate_Request_Preview := To_Unbounded_String
        (Build_Candidate_Request_Preview (State));
      Refresh_Validation (State);
   end Apply_Build_Candidate_To_UI_State;

   procedure Select_Build_Candidate
     (State        : in out Public_Build_UI_State;
      Candidate_Id : String)
   is
   begin
      for Candidate of State.Build_Candidates loop
         if To_String (Candidate.Candidate_Id) = Candidate_Id then
            Apply_Build_Candidate_To_UI_State (State, Candidate);
            return;
         end if;
      end loop;

      Invalidate_Consent (State);
      Clear_Candidate_Application (State, Localization.Text ("ui.build_candidate_not_found"));
      Refresh_Validation (State);
   end Select_Build_Candidate;

   procedure Clear_Selected_Build_Candidate
     (State : in out Public_Build_UI_State)
   is
   begin
      Invalidate_Consent (State);
      Clear_Candidate_Application (State, Localization.Text ("ui.no_build_candidate_selected"));
      Refresh_Validation (State);
   end Clear_Selected_Build_Candidate;

   function Candidate_Count
     (State : Public_Build_UI_State) return Natural
   is
   begin
      return Natural (State.Build_Candidates.Length);
   end Candidate_Count;


   procedure Set_Build_Mode
     (State : in out Public_Build_UI_State;
      Mode  : Build_UI_Build_Mode)
   is
   begin
      if State.Selected_Build_Mode /= Mode then
         State.Selected_Build_Mode := Mode;
         Apply_Build_Mode_Arguments (State);
         Invalidate_Consent (State);
         if State.Candidate_Applied_To_Request then
            State.Candidate_Request_Preview := To_Unbounded_String
              (Build_Candidate_Request_Preview (State));
         end if;
      end if;
      Refresh_Validation (State);
   end Set_Build_Mode;

   procedure Toggle_Diagnostics_Ingestion
     (State : in out Public_Build_UI_State)
   is
   begin
      Set_Show_Diagnostics_On_Result
        (State, not State.Show_Diagnostics_On_Result);
   end Toggle_Diagnostics_Ingestion;

   function Selected_Action_Row
     (State : Public_Build_UI_State;
      Count : Natural) return Natural
   is
   begin
      if Count = 0 or else State.Selected_Action_Row = 0 then
         return 0;
      elsif State.Selected_Action_Row > Count then
         return Count;
      else
         return State.Selected_Action_Row;
      end if;
   end Selected_Action_Row;

   function Action_Top_Row
     (State         : Public_Build_UI_State;
      Count         : Natural;
      Visible_Count : Natural) return Natural
   is
      Max_Top : constant Natural :=
        (if Count = 0 or else Visible_Count = 0 or else Count <= Visible_Count
         then 1
         else Count - Visible_Count + 1);
   begin
      if Count = 0 or else Visible_Count = 0 then
         return 1;
      elsif State.Action_Top_Row = 0 then
         return 1;
      elsif State.Action_Top_Row > Max_Top then
         return Max_Top;
      else
         return State.Action_Top_Row;
      end if;
   end Action_Top_Row;

   procedure Ensure_Selected_Action_Row_Visible
     (State         : in out Public_Build_UI_State;
      Count         : Natural;
      Visible_Count : Natural)
   is
      Selected : constant Natural := Selected_Action_Row (State, Count);
      Top      : Natural := Action_Top_Row (State, Count, Visible_Count);
   begin
      if Count = 0 or else Visible_Count = 0 then
         State.Action_Top_Row := 1;
      elsif Selected = 0 then
         State.Action_Top_Row := Top;
      elsif Selected < Top then
         State.Action_Top_Row := Selected;
      elsif Selected >= Top + Visible_Count then
         State.Action_Top_Row := Selected - Visible_Count + 1;
      else
         State.Action_Top_Row := Top;
      end if;
   end Ensure_Selected_Action_Row_Visible;

   procedure Scroll_Action_Rows
     (State         : in out Public_Build_UI_State;
      Count         : Natural;
      Visible_Count : Natural;
      Amount        : Integer)
   is
      Top : constant Natural := Action_Top_Row (State, Count, Visible_Count);
      Next : Integer := Integer (Top) + Amount;
      Max_Top : constant Natural :=
        (if Count = 0 or else Visible_Count = 0 or else Count <= Visible_Count
         then 1
         else Count - Visible_Count + 1);
   begin
      if Next < 1 then
         Next := 1;
      elsif Next > Integer (Max_Top) then
         Next := Integer (Max_Top);
      end if;
      State.Action_Top_Row := Natural (Next);
   end Scroll_Action_Rows;

   procedure Select_Next_Action_Row
     (State : in out Public_Build_UI_State;
      Count : Natural)
   is
      Current : constant Natural := Selected_Action_Row (State, Count);
   begin
      if Count = 0 then
         State.Selected_Action_Row := 0;
      elsif Current = 0 or else Current >= Count then
         State.Selected_Action_Row := 1;
      else
         State.Selected_Action_Row := Current + 1;
      end if;
      Ensure_Selected_Action_Row_Visible (State, Count, Count);
   end Select_Next_Action_Row;

   procedure Select_Previous_Action_Row
     (State : in out Public_Build_UI_State;
      Count : Natural)
   is
      Current : constant Natural := Selected_Action_Row (State, Count);
   begin
      if Count = 0 then
         State.Selected_Action_Row := 0;
      elsif Current <= 1 then
         State.Selected_Action_Row := Count;
      else
         State.Selected_Action_Row := Current - 1;
      end if;
      Ensure_Selected_Action_Row_Visible (State, Count, Count);
   end Select_Previous_Action_Row;

   procedure Set_Selected_Action_Row
     (State : in out Public_Build_UI_State;
      Row   : Natural;
      Count : Natural)
   is
   begin
      if Count = 0 or else Row = 0 then
         State.Selected_Action_Row := 0;
      elsif Row > Count then
         State.Selected_Action_Row := Count;
      else
         State.Selected_Action_Row := Row;
      end if;
      Ensure_Selected_Action_Row_Visible (State, Count, Count);
   end Set_Selected_Action_Row;

   procedure Cycle_Output_Capture_Limit
     (State : in out Public_Build_UI_State)
   is
   begin
      case State.Output_Capture_Limit is
         when Build_UI_Output_Capture_Small =>
            State.Output_Capture_Limit := Build_UI_Output_Capture_Normal;
         when Build_UI_Output_Capture_Normal =>
            State.Output_Capture_Limit := Build_UI_Output_Capture_Large;
         when Build_UI_Output_Capture_Large =>
            State.Output_Capture_Limit := Build_UI_Output_Capture_Small;
      end case;
      Invalidate_Consent (State);
      if State.Candidate_Applied_To_Request then
         State.Candidate_Request_Preview := To_Unbounded_String
           (Build_Candidate_Request_Preview (State));
      end if;
      Refresh_Validation (State);
   end Cycle_Output_Capture_Limit;

   procedure Toggle_Verbose_Output
     (State : in out Public_Build_UI_State)
   is
   begin
      if not Gpr_Flags_Supported_For_Request (State) then
         Refresh_Validation (State);
         return;
      end if;
      State.Option_Verbose_Output := not State.Option_Verbose_Output;
      Set_Fixed_Argument
        (State.Structured_Arguments, "-v", State.Option_Verbose_Output);
      Invalidate_Consent (State);
      if State.Candidate_Applied_To_Request then
         State.Candidate_Request_Preview := To_Unbounded_String
           (Build_Candidate_Request_Preview (State));
      end if;
      Refresh_Validation (State);
   end Toggle_Verbose_Output;

   procedure Toggle_Keep_Going
     (State : in out Public_Build_UI_State)
   is
   begin
      if not Gpr_Flags_Supported_For_Request (State) then
         Refresh_Validation (State);
         return;
      end if;
      State.Option_Keep_Going := not State.Option_Keep_Going;
      Set_Fixed_Argument
        (State.Structured_Arguments, "-k", State.Option_Keep_Going);
      Invalidate_Consent (State);
      if State.Candidate_Applied_To_Request then
         State.Candidate_Request_Preview := To_Unbounded_String
           (Build_Candidate_Request_Preview (State));
      end if;
      Refresh_Validation (State);
   end Toggle_Keep_Going;

   procedure Toggle_Warnings_As_Errors
     (State : in out Public_Build_UI_State)
   is
   begin
      --  does not expose this flag as an implemented request option:
      --  there is no retained fixed argv-token mapping here, so the command is
      --  a no-op rather than a hidden/freeform argument path.
      State.Option_Warnings_As_Errors := False;
      Refresh_Validation (State);
   end Toggle_Warnings_As_Errors;

   procedure Toggle_Force_Rebuild
     (State : in out Public_Build_UI_State)
   is
   begin
      --  does not expose this flag as an implemented request option:
      --  there is no retained fixed argv-token mapping here, so the command is
      --  a no-op rather than a hidden/freeform argument path.
      State.Option_Force_Rebuild := False;
      Refresh_Validation (State);
   end Toggle_Force_Rebuild;

   procedure Acknowledge_Consent (State : in out Public_Build_UI_State) is
   begin
      State.Consent_Acknowledged := True;
      State.Consent_Request_Identity := To_Unbounded_String
        (Current_Request_Identity (State));
      if Validate_Build_UI_State (State) /= Build_UI_Valid then
         State.Consent_Acknowledged := False;
         State.Consent_Request_Identity := Null_Unbounded_String;
      end if;
      Refresh_Validation (State);
   end Acknowledge_Consent;

   procedure Clear_Consent (State : in out Public_Build_UI_State) is
   begin
      State.Consent_Acknowledged := False;
      State.Consent_Request_Identity := Null_Unbounded_String;
      State.Pending_Public_Build_Request := False;
      Refresh_Validation (State);
   end Clear_Consent;

   function Validate_Build_UI_State
     (State : Public_Build_UI_State) return Public_Build_UI_Validation_Status
   is
   begin
      if not State.Build_UI_Visible then
         return Build_UI_Rejected_Not_Visible;
      end if;

      if not Arguments_Are_Structured_And_Safe (State.Structured_Arguments) then
         return Build_UI_Rejected_Unsafe_Arguments;
      end if;

      if (not State.Candidate_Applied_To_Request)
        or else To_String (State.Selected_Build_Candidate_Id)'Length = 0
      then
         return Build_UI_Rejected_No_Candidate_Selected;
      end if;

      if State.Selected_Candidate_Stale
        or else State.Selected_Build_Candidate_Status /=
          Editor.Build_Candidates.Build_Candidate_Valid
      then
         return Build_UI_Rejected_Selected_Candidate_Stale;
      end if;

      case State.Selected_Build_Tool is
         when Build_UI_No_Tool =>
            return Build_UI_Rejected_No_Tool;
         when Build_UI_Custom_Disallowed_For_Now =>
            return Build_UI_Rejected_Custom_Tool;
         when Build_UI_GPRbuild | Build_UI_Alire =>
            null;
      end case;

      if not Mode_Supported_For_Request (State, State.Selected_Build_Mode) then
         return Build_UI_Rejected_Unsupported_Request_Option;
      end if;

      if State.Option_Warnings_As_Errors or else State.Option_Force_Rebuild then
         return Build_UI_Rejected_Unsupported_Request_Option;
      end if;

      if (State.Option_Verbose_Output or else State.Option_Keep_Going)
        and then not Gpr_Flags_Supported_For_Request (State)
      then
         return Build_UI_Rejected_Unsupported_Request_Option;
      end if;

      declare
         Working_Status : constant Editor.Build_Working_Context.Build_Working_Context_Validation_Status :=
           Editor.Build_Working_Context.Validate_Build_Working_Context
             (State.Selected_Working_Context);
      begin
         case Working_Status is
            when Editor.Build_Working_Context.Build_Working_Context_Valid =>
               null;
            when Editor.Build_Working_Context.Build_Working_Context_Rejected_None =>
               return Build_UI_Rejected_Working_Context_Required;
            when Editor.Build_Working_Context.Build_Working_Context_Rejected_Unavailable =>
               return Build_UI_Rejected_Working_Context_Unavailable;
            when others =>
               return Build_UI_Rejected_Unsafe_Working_Context;
         end case;
      end;

      if not State.Consent_Acknowledged then
         return Build_UI_Rejected_Missing_Consent;
      end if;

      if To_String (State.Consent_Request_Identity) /= Current_Request_Identity (State) then
         return Build_UI_Rejected_Stale_Consent;
      end if;

      return Build_UI_Valid;
   end Validate_Build_UI_State;

   function Validation_Message
     (Status : Public_Build_UI_Validation_Status) return String
   is
   begin
      case Status is
         when Build_UI_Valid =>
            return Localization.Text ("ui.build_request_ready");
         when Build_UI_Rejected_Not_Visible =>
            return Localization.Text ("ui.build_output_is_closed_open_build_output_before_running");
         when Build_UI_Rejected_No_Tool =>
            return Localization.Text ("ui.build_run_unavailable_choose_a_build_tool_first");
         when Build_UI_Rejected_Custom_Tool =>
            return Localization.Text ("ui.build_run_unavailable_custom_shell_commands_are_not_supp");
         when Build_UI_Rejected_No_Candidate_Selected =>
            return Localization.Text ("ui.build_run_unavailable_no_build_candidate_selected");
         when Build_UI_Rejected_Selected_Candidate_Stale =>
            return Localization.Text ("ui.build_run_unavailable_selected_build_candidate_is_stale");
         when Build_UI_Rejected_Missing_Consent =>
            return Localization.Text ("ui.build_run_unavailable_review_the_request_and_acknowledge");
         when Build_UI_Rejected_Unsafe_Arguments =>
            return Localization.Text ("ui.build_run_unavailable_arguments_must_be_structured_token");
         when Build_UI_Rejected_Unsupported_Request_Option =>
            return Localization.Text ("ui.build_run_unavailable_request_option_is_not_supported_fo");
         when Build_UI_Rejected_Working_Context_Required =>
            return Localization.Text ("ui.build_run_unavailable_no_project_working_context_selecte");
         when Build_UI_Rejected_Working_Context_Unavailable =>
            return Localization.Text ("ui.build_run_unavailable_selected_project_working_context_i");
         when Build_UI_Rejected_Unsafe_Working_Context =>
            return Localization.Text ("ui.build_run_unavailable_working_context_must_come_from_the");
         when Build_UI_Rejected_Stale_Consent =>
            return Localization.Text ("ui.build_run_unavailable_consent_is_stale_after_the_request");
         when Build_UI_Rejected_Execution_Backend_Disabled =>
            return Localization.Text ("ui.build_run_unavailable_execution_backend_is_disabled");
      end case;
   end Validation_Message;

   function Recovery_Message
     (Status : Public_Build_UI_Validation_Status) return String
   is
   begin
      case Status is
         when Build_UI_Valid =>
            return Localization.Text ("ui.run_build");
         when Build_UI_Rejected_Not_Visible =>
            return Localization.Text ("ui.open_build_output");
         when Build_UI_Rejected_No_Tool =>
            return Localization.Text ("ui.choose_a_supported_build_tool");
         when Build_UI_Rejected_Custom_Tool =>
            return Localization.Text ("ui.choose_gprbuild_or_alire");
         when Build_UI_Rejected_No_Candidate_Selected =>
            return Localization.Text ("ui.refresh_build_candidates_and_select_one");
         when Build_UI_Rejected_Selected_Candidate_Stale =>
            return Localization.Text ("ui.refresh_build_candidates");
         when Build_UI_Rejected_Missing_Consent =>
            return Localization.Text ("ui.review_the_request_and_acknowledge_consent");
         when Build_UI_Rejected_Unsafe_Arguments =>
            return Localization.Text ("ui.use_structured_build_arguments");
         when Build_UI_Rejected_Unsupported_Request_Option =>
            return Localization.Text ("ui.change_unsupported_request_options");
         when Build_UI_Rejected_Working_Context_Required =>
            return Localization.Text ("ui.select_a_project_working_directory");
         when Build_UI_Rejected_Working_Context_Unavailable =>
            return Localization.Text ("ui.refresh_the_project_working_context");
         when Build_UI_Rejected_Unsafe_Working_Context =>
            return Localization.Text ("ui.use_the_current_project_or_workspace_context");
         when Build_UI_Rejected_Stale_Consent =>
            return Localization.Text ("ui.review_changed_request_and_acknowledge_consent_again");
         when Build_UI_Rejected_Execution_Backend_Disabled =>
            return Localization.Text ("ui.enable_bounded_build_execution_policy");
      end case;
   end Recovery_Message;

   function Candidate_Count_Label (Count : Natural) return String is
   begin
      if Count = 0 then
         return Localization.Text ("ui.no_build_candidates");
      elsif Count = 1 then
         return Localization.Text ("ui.tpl.build_candidate");
      else
         return " " & Localization.Text
                  ("ui.tpl.build_candidates_2", "count",
                   Localization.Number (Count));
      end if;
   end Candidate_Count_Label;


   function Tool_Label
     (Tool : Public_Build_Tool_Selection) return String
   is
   begin
      case Tool is
         when Build_UI_No_Tool => return Localization.Text ("ui.no_build_tool_selected_2");
         when Build_UI_GPRbuild => return "gprbuild";
         when Build_UI_Alire => return "alire";
         when Build_UI_Custom_Disallowed_For_Now => return Localization.Text ("ui.custom_command_disabled");
      end case;
   end Tool_Label;

   function Candidate_Kind_Label
     (Kind : Editor.Build_Candidates.Build_Candidate_Kind) return String
   is
   begin
      case Kind is
         when Editor.Build_Candidates.Build_Candidate_None =>
            return Localization.Text ("ui.none_2");
         when Editor.Build_Candidates.Build_Candidate_Alire_Project =>
            return Localization.Text ("ui.alire_project");
         when Editor.Build_Candidates.Build_Candidate_Gpr_Project =>
            return Localization.Text ("ui.gpr_project");
         when Editor.Build_Candidates.Build_Candidate_Manual_Request =>
            return Localization.Text ("ui.manual_request");
      end case;
   end Candidate_Kind_Label;

   function External_Tool_Label
     (Tool : Editor.External_Producers.Build_Types.Build_Tool_Kind) return String
   is
   begin
      return Tool_Label (Tool_From_Candidate (Tool));
   end External_Tool_Label;

   function Candidate_Validation_Label
     (Status : Editor.Build_Candidates.Build_Candidate_Validation_Status)
      return String
   is
   begin
      case Status is
         when Editor.Build_Candidates.Build_Candidate_Valid =>
            return Localization.Text ("ui.candidate_ready");
         when Editor.Build_Candidates.Build_Candidate_Unavailable =>
            return Localization.Text ("ui.build_ui.candidate_unavailable_no_context");
         when Editor.Build_Candidates.Build_Candidate_Rejected_Unstructured =>
            return Localization.Text ("ui.build_ui.candidate_rejected_unstructured");
         when Editor.Build_Candidates.Build_Candidate_Rejected_Unsafe_Source =>
            return Localization.Text ("ui.build_ui.candidate_rejected_unsafe_source");
         when Editor.Build_Candidates.Build_Candidate_Rejected_Shell_Text =>
            return Localization.Text ("ui.build_ui.candidate_rejected_shell_text");
         when Editor.Build_Candidates.Build_Candidate_Rejected_Persisted_State =>
            return Localization.Text ("ui.build_ui.candidate_rejected_persisted");
      end case;
   end Candidate_Validation_Label;

   function Refresh_Status_Label
     (Status : Build_Candidate_Refresh_Status) return String
   is
   begin
      case Status is
         when Build_Candidate_Refresh_Not_Requested =>
            return Localization.Text ("ui.build_candidates_not_refreshed_yet");
         when Build_Candidate_Refresh_Succeeded =>
            return Localization.Text ("ui.build_candidates_refreshed");
         when Build_Candidate_Refresh_No_Project_Context =>
            return Localization.Text ("ui.no_project_open_sentence");
         when Build_Candidate_Refresh_No_Candidates =>
            return Localization.Text ("ui.build_candidates_refreshed_no_candidates");
         when Build_Candidate_Refresh_Failed =>
            return Localization.Text ("ui.build_candidate_refresh_failed");
      end case;
   end Refresh_Status_Label;

   --  Where the user's consent to the current build request stands.
   type Consent_Standing is (Consent_Missing, Consent_Stale, Consent_Current);

   function Consent_Standing_Of
     (State : Public_Build_UI_State) return Consent_Standing
   is
   begin
      if State.Consent_Acknowledged
        and then To_String (State.Consent_Request_Identity) =
          Current_Request_Identity (State)
      then
         return Consent_Current;
      elsif State.Consent_Acknowledged then
         return Consent_Stale;
      else
         return Consent_Missing;
      end if;
   end Consent_Standing_Of;

   function Consent_Label
     (State : Public_Build_UI_State) return String
   is
   begin
      case Consent_Standing_Of (State) is
         when Consent_Current =>
            return Localization.Text ("ui.consent_acknowledged_for_current_build_request");
         when Consent_Stale =>
            return Localization.Text ("ui.consent_stale_review_the_changed_build_request");
         when Consent_Missing =>
            return Localization.Text ("ui.consent_missing_review_and_acknowledge_the_build_request");
      end case;
   end Consent_Label;

   function Working_Context_Kind_Label
     (Kind : Editor.Build_Working_Context.Build_Working_Context_Kind)
      return String
   is
   begin
      return Editor.Build_Working_Context.Build_Working_Context_Kind'Image (Kind);
   end Working_Context_Kind_Label;

   function Build_Candidate_Rows
     (State : Public_Build_UI_State) return Build_UI_Candidate_Row_Vector
   is
      Rows : Build_UI_Candidate_Row_Vector :=
        Build_UI_Candidate_Row_Vectors.Empty_Vector;
      Selected_Id : constant String := To_String (State.Selected_Build_Candidate_Id);
   begin
      for Candidate of State.Build_Candidates loop
         declare
            Candidate_Id : constant String := To_String (Candidate.Candidate_Id);
            Selected : constant Boolean :=
              Selected_Id'Length > 0 and then Candidate_Id = Selected_Id;
            Source : constant String :=
              Editor.Build_Candidates.Build_Candidate_Source_Kind_Label
                (Candidate.Discovery_Source) & ": " &
              Editor.Build_Candidates.Build_Candidate_Project_Relative_Label
                (Candidate);
            Disabled : constant String :=
              Editor.Build_Candidates.Build_Candidate_Disabled_Reason (Candidate);
         begin
            Rows.Append
              (Build_UI_Candidate_Row'
                (Candidate_Id => Candidate.Candidate_Id,
                Display_Label => Candidate.Display_Label,
                Candidate_Kind_Label => To_Unbounded_String
                  (Candidate_Kind_Label (Candidate.Candidate_Kind)),
                Tool_Kind_Label => To_Unbounded_String
                  (External_Tool_Label (Candidate.Tool_Kind)),
                Source_Label => To_Unbounded_String (Source),
                Selected => Selected,
                Stale => Selected and then State.Selected_Candidate_Stale,
                Validation_Label => To_Unbounded_String
                  ((if Disabled'Length > 0 then Disabled
                    else Candidate_Validation_Label
                      (Editor.Build_Candidates.Validate_Candidate (Candidate))))));
         end;
      end loop;
      return Rows;
   end Build_Candidate_Rows;

   function Selected_Candidate_Summary_Label
     (Rows : Build_UI_Candidate_Row_Vector) return String
   is
   begin
      if Natural (Rows.Length) = 0 then
         return Localization.Text ("ui.no_build_candidates_refresh_build_candidates");
      end if;

      for Row of Rows loop
         if Row.Selected then
            return Localization.Text
                     ("ui.tpl.selected_candidate_2",
                      Arguments =>
                        [Localization.Argument_Of ("display_label", To_String (Row.Display_Label)),
                         Localization.Argument_Of ("tool_kind_label", To_String (Row.Tool_Kind_Label)),
                         Localization.Argument_Of ("validation_label", To_String (Row.Validation_Label))]);
         end if;
      end loop;

      return Localization.Text ("ui.no_build_candidate_selected_select_a_build_candidate");
   end Selected_Candidate_Summary_Label;

   function Next_Action_Label
     (State  : Public_Build_UI_State;
      Status : Public_Build_UI_Validation_Status) return String
   is
   begin
      if Natural (State.Build_Candidates.Length) = 0 then
         return Localization.Text ("ui.next_refresh_build_candidates");
      elsif Length (State.Selected_Build_Candidate_Id) = 0 then
         return Localization.Text ("ui.next_select_a_build_candidate");
      elsif Status = Build_UI_Rejected_Missing_Consent
        or else Status = Build_UI_Rejected_Stale_Consent
      then
         return Localization.Text ("ui.next_review_request_and_acknowledge_consent");
      elsif Status = Build_UI_Valid then
         return Localization.Text ("ui.next_run_build");
      else
         return Localization.Text ("ui.tpl.next_resolve", "validation_message", Validation_Message (Status));
      end if;
   end Next_Action_Label;

   function Build_Request_Preview
     (State : Public_Build_UI_State) return Build_UI_Request_Preview
   is
      Mode : constant Build_UI_Request_Mode :=
        (if State.Candidate_Applied_To_Request then
            Build_UI_Request_Mode_Candidate_Derived
         else
            Build_UI_Request_Mode_Manual);
   begin
      return
        (Request_Mode => Mode,
         Request_Mode_Label => To_Unbounded_String
           ((if Mode = Build_UI_Request_Mode_Candidate_Derived then
               Localization.Text ("ui.build_ui.candidate_derived")
             else
               Localization.Text ("ui.no_selected_candidate"))),
         Tool_Kind_Label => To_Unbounded_String
           (Tool_Label (State.Selected_Build_Tool)),
         Argv_Tokens => State.Structured_Arguments,
         Working_Context_Label => To_Unbounded_String
           (Editor.Build_Working_Context.Build_Working_Context_Display_Label
              (State.Selected_Working_Context)),
         Selected_Candidate_Label =>
           (if To_String (State.Selected_Build_Candidate_Id)'Length = 0 then
               Null_Unbounded_String
            else
               State.Build_Target_Label),
         Build_Mode_Label => To_Unbounded_String
           (Build_Mode_Label (State.Selected_Build_Mode)),
         Diagnostics_Label => To_Unbounded_String
           ((if State.Show_Diagnostics_On_Result then
               Localization.Text ("ui.diagnostics_requested_after_build")
             else
               Localization.Text ("ui.diagnostics_not_requested_after_build"))),
         Output_Capture_Limit_Label => To_Unbounded_String
           (Output_Capture_Limit_Label (State.Output_Capture_Limit)),
         Request_Option_Rows => Option_Rows (State),
         Request_Identity_Label => To_Unbounded_String
           (Current_Request_Identity (State)),
         Consent_Label => To_Unbounded_String (Consent_Label (State)),
         Availability_Label => To_Unbounded_String
           (Validation_Message (Validate_Build_UI_State (State))));
   end Build_Request_Preview;

   function Build_Working_Context_View
     (State : Public_Build_UI_State) return Build_UI_Working_Context_View
   is
      Status : constant Editor.Build_Working_Context.Build_Working_Context_Validation_Status :=
        Editor.Build_Working_Context.Validate_Build_Working_Context
          (State.Selected_Working_Context);
      Message : constant String :=
        Editor.Build_Working_Context.Build_Working_Context_Message (Status);
   begin
      return
        (Kind_Label => To_Unbounded_String
           (Working_Context_Kind_Label (State.Selected_Working_Context.Kind)),
         Display_Label => To_Unbounded_String
           (Editor.Build_Working_Context.Build_Working_Context_Display_Label
              (State.Selected_Working_Context)),
         Validation_Label => To_Unbounded_String (Message),
         Unavailable_Reason =>
           (if Status = Editor.Build_Working_Context.Build_Working_Context_Valid then
               Null_Unbounded_String
            else
               To_Unbounded_String (Message)));
   end Build_Working_Context_View;


   function Build_Diagnostics_View
     (Summary : Editor.Build_Result_Summary.Latest_Build_Result_Summary)
      return Build_UI_Diagnostics_View
   is
      use type Editor.Build_Result_Summary.Diagnostics_Ingestion_Summary_Status;
      Status : constant Editor.Build_Result_Summary.Diagnostics_Ingestion_Summary_Status :=
        Summary.Diagnostics_Ingestion_Status;
      Count_Text : constant String :=
        (if Summary.Has_Diagnostics_Count
            and then Summary.Diagnostics_Count_If_Available > 0 then
            (if Summary.Has_Diagnostics_Severity_Counts then
                Localization.Text
                  ("ui.tpl.diagnostics_produced_errors_warnings_info_notes_un_2",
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
                         Localization.Number (Summary.Diagnostics_Unknown_Count))])
             else
                Localization.Text
                  ("ui.tpl.diagnostics_produced_2", "diagnostics_count_if_available",
                   Localization.Number (Summary.Diagnostics_Count_If_Available)))
         elsif Summary.Has_Diagnostics_Count
            and then Summary.Diagnostics_Count_If_Available = 0 then
            Localization.Text ("ui.no_diagnostics_sentence")
         elsif Status = Editor.Build_Result_Summary.Diagnostics_Ingestion_No_Diagnostics then
            Localization.Text ("ui.no_diagnostics_sentence")
         elsif Status = Editor.Build_Result_Summary.Diagnostics_Ingestion_Not_Requested then
            Localization.Text ("ui.diagnostics_not_requested")
         elsif Status = Editor.Build_Result_Summary.Diagnostics_Ingestion_Disabled then
            Localization.Text ("ui.diagnostics_ingestion_disabled")
         elsif Status = Editor.Build_Result_Summary.Diagnostics_Ingestion_Failed then
            Localization.Text ("ui.diagnostics_ingestion_failed")
         else
            Localization.Text ("ui.diagnostics_status_unavailable"));
      Can_Reveal : constant Boolean :=
        (Status in Editor.Build_Result_Summary.Diagnostics_Ingestion_Succeeded |
                   Editor.Build_Result_Summary.Diagnostics_Ingestion_Parse_Partial)
        and then Summary.Has_Diagnostics_Count
        and then Summary.Diagnostics_Count_If_Available > 0;
   begin
      return
        (Status_Label => To_Unbounded_String
           (Editor.Build_Result_Summary.Diagnostics_Label (Summary)),
         Count_Label => To_Unbounded_String (Count_Text),
         Reveal_Available => Can_Reveal,
         Reveal_Command_Name =>
           (if Can_Reveal then To_Unbounded_String ("diagnostics.show")
            else Null_Unbounded_String),
         Reveal_Label =>
           (if Can_Reveal then To_Unbounded_String
              (Localization.Text
                 ("ui.tpl.show_diagnostics", "diagnostics_count_if_available",
                  Localization.Number (Summary.Diagnostics_Count_If_Available)))
            else To_Unbounded_String (Localization.Text ("ui.no_diagnostics_to_reveal_yet"))),
         Open_Source_Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name
              (Editor.Command_Ids.Command_Diagnostic_Open_Source)),
         Open_Source_Available => Can_Reveal,
         Open_Source_Unavailable_Reason =>
           (if Can_Reveal then Null_Unbounded_String
            else To_Unbounded_String (Localization.Text ("ui.diagnostics_are_not_available_yet"))),
         Suppress_Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name
              (Editor.Command_Ids.Command_Diagnostic_Suppress_Selected)),
         Suppress_Available => Can_Reveal,
         Suppress_Unavailable_Reason =>
           (if Can_Reveal then Null_Unbounded_String
            else To_Unbounded_String (Localization.Text ("ui.diagnostics_are_not_available_yet"))),
         Suppressed_Count_Label => To_Unbounded_String (Localization.Text ("ui.suppressed_0")),
         Show_Suppressed_Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name
              (Editor.Command_Ids.Command_Diagnostic_Show_Suppressed)),
         Show_Suppressed_Available => False,
         Show_Suppressed_Unavailable_Reason =>
           To_Unbounded_String (Localization.Text ("ui.no_suppressed_diagnostics")),
         Restore_Suppressed_Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name
              (Editor.Command_Ids.Command_Diagnostic_Restore_Last_Suppressed)),
         Restore_Suppressed_Available => False,
         Restore_Suppressed_Unavailable_Reason =>
           To_Unbounded_String (Localization.Text ("ui.no_suppressed_diagnostics")),
         Quick_Fix_Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name
              (Editor.Command_Ids.Command_Diagnostic_Apply_Quick_Fix)),
         Quick_Fix_Label => To_Unbounded_String (Localization.Text ("ui.apply_quick_fix")),
         Quick_Fix_Detail => To_Unbounded_String (Localization.Text ("ui.select_a_diagnostic_with_a_quick_fix")),
         Quick_Fix_Available => False,
         Quick_Fix_Unavailable_Reason =>
           To_Unbounded_String (Localization.Text ("ui.select_a_diagnostic_with_a_quick_fix")),
         Action_Summary_Label => To_Unbounded_String
           ((if Can_Reveal then Localization.Text ("ui.actions_reveal_open_source_suppress_quick_fix")
             else Localization.Text ("ui.actions_unavailable_until_diagnostics_are_produced"))));
   end Build_Diagnostics_View;

   function Action_Row
     (Label           : String;
      Command         : Editor.Command_Ids.Command_Id;
      Enabled         : Boolean;
      Disabled_Reason : String := "") return Build_UI_Action_Row
   is
   begin
      return
        (Label => To_Unbounded_String (Label),
         Command_Name => To_Unbounded_String
           (Editor.Commands.Name_Metadata.Stable_Command_Name (Command)),
         Enabled => Enabled,
         Selected => False,
         Diagnostic_Index => 0,
         Quick_Fix_Action_Index => 0,
         Disabled_Reason =>
           (if Enabled then Null_Unbounded_String
            else To_Unbounded_String (Disabled_Reason)));
   end Action_Row;

   function Build_Action_Rows
     (State  : Public_Build_UI_State;
      Status : Public_Build_UI_Validation_Status)
      return Build_UI_Action_Row_Vector
   is
      Rows : Build_UI_Action_Row_Vector := Build_UI_Action_Row_Vectors.Empty_Vector;
      Candidate_Command : constant Editor.Command_Ids.Command_Id :=
        (if Natural (State.Build_Candidates.Length) > 0
         and then Length (State.Selected_Build_Candidate_Id) = 0
         then Editor.Command_Ids.Command_Build_Select_Next_Candidate
         else Editor.Command_Ids.Command_Build_Refresh_Candidates);
      Candidate_Label : constant String :=
        (if Candidate_Command = Editor.Command_Ids.Command_Build_Select_Next_Candidate
         then Localization.Text ("ui.select_a_build_candidate")
         else Localization.Text ("ui.refresh_build_candidates"));
      Consent_Ready : constant Boolean :=
        State.Build_UI_Visible and then not State.Consent_Acknowledged;
      Run_Ready : constant Boolean := Status = Build_UI_Valid;
   begin
      Rows.Append
        (Action_Row
           (Candidate_Label,
            Candidate_Command,
            State.Build_UI_Visible,
            Localization.Text ("ui.build_ui_is_hidden")));
      Rows.Append
        (Action_Row
           (Localization.Text ("ui.review_and_acknowledge_consent"),
            Editor.Command_Ids.Command_Build_Acknowledge_Consent,
            Consent_Ready,
            (if State.Consent_Acknowledged
             then Localization.Text ("ui.consent_already_acknowledged")
             else Localization.Text ("ui.build_ui_is_hidden"))));
      Rows.Append
        (Action_Row
           (Localization.Text ("ui.run_build"),
            Editor.Command_Ids.Command_Build_Run,
            Run_Ready,
            Validation_Message (Status)));
      declare
         Selected : constant Natural :=
           Selected_Action_Row (State, Natural (Rows.Length));
      begin
         if Selected > 0 then
            declare
               Row : Build_UI_Action_Row := Rows.Element (Selected - 1);
            begin
               Row.Selected := True;
               Rows.Replace_Element (Selected - 1, Row);
            end;
         end if;
      end;
      return Rows;
   end Build_Action_Rows;

   function Build_Render_Snapshot
     (State   : Public_Build_UI_State;
      Summary : Editor.Build_Result_Summary.Latest_Build_Result_Summary;
      Details : Editor.Build_Output_Details.Latest_Build_Output_Details)
      return Build_UI_Render_Snapshot
   is
      Status : constant Public_Build_UI_Validation_Status :=
        Validate_Build_UI_State (State);
      Rows : constant Build_UI_Candidate_Row_Vector := Build_Candidate_Rows (State);
   begin
      return
        (Visible => State.Build_UI_Visible,
         Focused => State.Build_UI_Focused,
         No_Project =>
           State.Candidate_Refresh_Status = Build_Candidate_Refresh_No_Project_Context,
         No_Candidates => Natural (State.Build_Candidates.Length) = 0,
         Candidate_Count => Natural (State.Build_Candidates.Length),
         Candidate_Count_Label => To_Unbounded_String
           (Candidate_Count_Label (Natural (State.Build_Candidates.Length))),
         Selected_Candidate_Summary_Label => To_Unbounded_String
           (Selected_Candidate_Summary_Label (Rows)),
         Candidate_Refresh_Action_Label =>
           (if Natural (State.Build_Candidates.Length) = 0 then
              To_Unbounded_String (Localization.Text ("ui.refresh_build_candidates"))
            elsif Length (State.Selected_Build_Candidate_Id) = 0 then
              To_Unbounded_String (Localization.Text ("ui.select_a_build_candidate"))
            else
              To_Unbounded_String (Localization.Text ("ui.refresh_build_candidates"))),
         Candidate_Refresh_Action_Command_Name =>
           (if Natural (State.Build_Candidates.Length) > 0
            and then Length (State.Selected_Build_Candidate_Id) = 0
            then To_Unbounded_String ("build.select-next-candidate")
            else To_Unbounded_String ("build.refresh-candidates")),
         Next_Action_Label => To_Unbounded_String (Next_Action_Label (State, Status)),
         Actions => Build_Action_Rows (State, Status),
         Candidates => Rows,
         Refresh_Status_Label => To_Unbounded_String
           (Refresh_Status_Label (State.Candidate_Refresh_Status)),
         Refresh_Message => State.Candidate_Refresh_Message,
         Request_Preview => Build_Request_Preview (State),
         Working_Context => Build_Working_Context_View (State),
         Consent_Required => Consent_Standing_Of (State) = Consent_Missing,
         Consent_Stale => Consent_Standing_Of (State) = Consent_Stale,
         Consent_Acknowledged => Consent_Standing_Of (State) = Consent_Current,
         Request_Valid => Status = Build_UI_Valid,
         Run_Command_Available => Status = Build_UI_Valid,
         Run_Available => Status = Build_UI_Valid,
         Request_Status_Label => To_Unbounded_String
           ((if Status = Build_UI_Valid
             then Localization.Text ("ui.build_request_valid")
             else Localization.Text ("ui.tpl.build_request_invalid", "reason", Validation_Message (Status)))),
         Request_Action_Command_Name =>
           To_Unbounded_String ("build.acknowledge-consent"),
         Run_Command_Status_Label => To_Unbounded_String
           ((if Status = Build_UI_Valid
             then Localization.Text ("ui.run_command_available")
             else Localization.Text ("ui.tpl.run_command_unavailable", "reason", Validation_Message (Status)))),
         Run_Action_Command_Name => To_Unbounded_String ("build.run"),
         Run_Availability_Label => To_Unbounded_String
           (Validation_Message (Status)),
         Run_Recovery_Hint => To_Unbounded_String
           (Recovery_Message (Status)),
         Latest_Result_Summary_Row_Label => To_Unbounded_String
           (Editor.Build_Result_Summary.Summary_Row_Label (Summary)),
         Latest_Result => Editor.Build_Result_Summary.Render_Snapshot (Summary),
         Output_Details => Editor.Build_Output_Details.Render_Snapshot (Details),
         Diagnostics_View => Build_Diagnostics_View (Summary));
   end Build_Render_Snapshot;

   function Build_Diagnostics_Surface_For
     (Snapshot : Build_UI_Render_Snapshot) return Build_Diagnostics_Surface
   is
   begin
      return
        (Latest_Result_Label => Snapshot.Latest_Result_Summary_Row_Label,
         Diagnostics_Status_Label => Snapshot.Diagnostics_View.Status_Label,
         Diagnostics_Count_Label => Snapshot.Diagnostics_View.Count_Label,
         Reveal_Command_Name => Snapshot.Diagnostics_View.Reveal_Command_Name,
         Reveal_Available => Snapshot.Diagnostics_View.Reveal_Available,
         Result_Visible => Snapshot.Latest_Result.Latest_Build_Result_Visible);
   end Build_Diagnostics_Surface_For;

   function Find_Action_Row
     (Snapshot                       : Build_UI_Render_Snapshot;
      Command_Name                   : String;
      Diagnostic_Index               : Natural := 0;
      Quick_Fix_Action_Index         : Natural := 0) return Natural
   is
   begin
      for I in Snapshot.Actions.First_Index .. Snapshot.Actions.Last_Index loop
         declare
            Row : constant Build_UI_Action_Row := Snapshot.Actions.Element (I);
         begin
            if To_String (Row.Command_Name) = Command_Name
              and then
                (Diagnostic_Index = 0
                 or else Row.Diagnostic_Index = Diagnostic_Index)
              and then
                (Quick_Fix_Action_Index = 0
                 or else Row.Quick_Fix_Action_Index = Quick_Fix_Action_Index)
            then
               return Natural (I) + 1;
            end if;
         end;
      end loop;
      return 0;
   end Find_Action_Row;

   function Assert_Build_Diagnostics_Surface_Is_Renderable
     (Surface : Build_Diagnostics_Surface) return Boolean
   is
   begin
      return Length (Surface.Diagnostics_Status_Label) > 0
        and then Length (Surface.Diagnostics_Count_Label) > 0
        and then (not Surface.Result_Visible
                  or else Length (Surface.Latest_Result_Label) > 0)
        and then (not Surface.Reveal_Available
                  or else To_String (Surface.Reveal_Command_Name) =
                    "diagnostics.show");
   end Assert_Build_Diagnostics_Surface_Is_Renderable;

   function Assert_Build_UI_Render_Snapshot_Is_Operable
     (Snapshot : Build_UI_Render_Snapshot) return Boolean
   is
   begin
      return (if Snapshot.Visible then
               (if Snapshot.Run_Available then
                  Length (Snapshot.Request_Preview.Tool_Kind_Label) > 0
                    and then Length (Snapshot.Request_Preview.Working_Context_Label) > 0
                else
                  Length (Snapshot.Request_Preview.Request_Mode_Label) > 0)
                 and then Length (Snapshot.Request_Preview.Consent_Label) > 0
                 and then Length (Snapshot.Run_Availability_Label) > 0
                 and then Natural (Snapshot.Actions.Length) >= 3
                 and then Snapshot.Candidate_Count = Natural (Snapshot.Candidates.Length)
              else
                 Snapshot.Candidate_Count = Natural (Snapshot.Candidates.Length));
   end Assert_Build_UI_Render_Snapshot_Is_Operable;

   function Assert_Action_Row_Metadata
     (Row                             : Build_UI_Action_Row;
      Expected_Command_Name           : String;
      Expected_Enabled                : Boolean;
      Expected_Disabled_Reason        : String;
      Expected_Diagnostic_Index       : Natural;
      Expected_Quick_Fix_Action_Index : Natural;
      Expected_Selected               : Boolean := False) return Boolean
   is
   begin
      return To_String (Row.Command_Name) = Expected_Command_Name
        and then Row.Enabled = Expected_Enabled
        and then To_String (Row.Disabled_Reason) = Expected_Disabled_Reason
        and then Row.Diagnostic_Index = Expected_Diagnostic_Index
        and then Row.Quick_Fix_Action_Index = Expected_Quick_Fix_Action_Index
        and then Row.Selected = Expected_Selected;
   end Assert_Action_Row_Metadata;

   function Assert_Build_UI_Result_Output_Diagnostics_Useful
     (Snapshot : Build_UI_Render_Snapshot) return Boolean
   is
   begin
      return (if Snapshot.Latest_Result.Latest_Build_Result_Visible then
                Length (Snapshot.Latest_Result.Latest_Build_Result_Status_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Command_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Request_Mode_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Duration_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Runner_Status_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Diagnostics_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Error_Count_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Warning_Count_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Primary_Message_Label) > 0
                and then Length (Snapshot.Latest_Result.Latest_Build_Result_Summary_Row_Label) > 0
                and then Length (Snapshot.Latest_Result_Summary_Row_Label) > 0
             else
                True)
        and then (if Snapshot.Output_Details.Output_Details_Visible
                    or else Snapshot.Output_Details.Output_Details_Available then
                     Length (Snapshot.Output_Details.Output_Details_Status_Label) > 0
                     and then Length (Snapshot.Output_Details.No_Output_Label) > 0
                     and then Length (Snapshot.Output_Details.Stdout_Truncation_Label) > 0
                     and then Length (Snapshot.Output_Details.Stderr_Truncation_Label) > 0
                     and then Length (Snapshot.Output_Details.Partial_Output_Label) > 0
                  else
                     True)
        and then Length (Snapshot.Diagnostics_View.Status_Label) > 0
        and then Length (Snapshot.Diagnostics_View.Count_Label) > 0
        and then Length (Snapshot.Diagnostics_View.Action_Summary_Label) > 0
        and then Length (Snapshot.Diagnostics_View.Open_Source_Command_Name) > 0
        and then Length (Snapshot.Diagnostics_View.Suppress_Command_Name) > 0
        and then Length (Snapshot.Diagnostics_View.Quick_Fix_Command_Name) > 0
        and then Length (Snapshot.Candidate_Count_Label) > 0
        and then Length (Snapshot.Selected_Candidate_Summary_Label) > 0
        and then Length (Snapshot.Candidate_Refresh_Action_Label) > 0
        and then Length (Snapshot.Candidate_Refresh_Action_Command_Name) > 0
        and then Length (Snapshot.Next_Action_Label) > 0
        and then Length (Snapshot.Request_Status_Label) > 0
        and then Length (Snapshot.Request_Action_Command_Name) > 0
        and then Length (Snapshot.Run_Command_Status_Label) > 0
        and then Length (Snapshot.Run_Action_Command_Name) > 0
        and then (not Snapshot.Diagnostics_View.Reveal_Available
                  or else To_String (Snapshot.Diagnostics_View.Reveal_Command_Name) =
                    "diagnostics.show")
        and then Assert_Build_Diagnostics_Surface_Is_Renderable
          (Build_Diagnostics_Surface_For (Snapshot));
   end Assert_Build_UI_Result_Output_Diagnostics_Useful;

   function Assert_Public_Build_Result_Output_UI_Coherent
     (State   : Public_Build_UI_State;
      Summary : Editor.Build_Result_Summary.Latest_Build_Result_Summary;
      Details : Editor.Build_Output_Details.Latest_Build_Output_Details)
      return Boolean
   is
      Snapshot : constant Build_UI_Render_Snapshot :=
        Build_Render_Snapshot (State, Summary, Details);
   begin
      return Assert_Build_UI_Render_Snapshot_Is_Operable (Snapshot)
        and then Assert_Build_UI_Result_Output_Diagnostics_Useful (Snapshot)
        and then Editor.Build_Result_Summary.Assert_Latest_Build_Result_Summary_Useful_For_Build_UI
          (Summary)
        and then Editor.Build_Output_Details.Assert_Build_Output_Details_Useful_For_Build_UI
          (Details)
        and then Assert_Build_UI_State_Is_Transient (State);
   end Assert_Public_Build_Result_Output_UI_Coherent;

   function Has_Raw_Shell_Command_Field
     (State : Public_Build_UI_State) return Boolean
   is
      pragma Unreferenced (State);
   begin
      return False;
   end Has_Raw_Shell_Command_Field;

   function Has_Remembered_Consent_Field
     (State : Public_Build_UI_State) return Boolean
   is
      pragma Unreferenced (State);
   begin
      return False;
   end Has_Remembered_Consent_Field;

   function Has_Candidate_Execution_Field
     (State : Public_Build_UI_State) return Boolean
   is
      pragma Unreferenced (State);
   begin
      return False;
   end Has_Candidate_Execution_Field;

   function Command_Palette_Can_Supply_Candidate
     (State : Public_Build_UI_State) return Boolean
   is
      pragma Unreferenced (State);
   begin
      return False;
   end Command_Palette_Can_Supply_Candidate;

   function Keybinding_Can_Supply_Candidate
     (State : Public_Build_UI_State) return Boolean
   is
      pragma Unreferenced (State);
   begin
      return False;
   end Keybinding_Can_Supply_Candidate;

   function Assert_Build_UI_State_Is_Transient
     (State : Public_Build_UI_State) return Boolean
   is
   begin
      return not Has_Raw_Shell_Command_Field (State)
        and then not Has_Remembered_Consent_Field (State)
        and then not Has_Candidate_Execution_Field (State)
        and then not Command_Palette_Can_Supply_Candidate (State)
        and then not Keybinding_Can_Supply_Candidate (State)
        and then Editor.Build_Candidates.Assert_Build_Candidate_List_Is_Deterministic
          (State.Build_Candidates)
        and then Editor.Build_Working_Context.Assert_Build_Working_Context_Is_Transient
          (State.Selected_Working_Context)
        and then Editor.Build_Working_Context.Assert_Build_Working_Context_Persistence_Excluded
          (State.Selected_Working_Context);
   end Assert_Build_UI_State_Is_Transient;



   function Assert_Build_Request_Is_Structured
     (State : Public_Build_UI_State) return Boolean
   is
   begin
      return not Has_Raw_Shell_Command_Field (State)
        and then Arguments_Are_Structured_And_Safe (State.Structured_Arguments)
        and then Tool_Label (State.Selected_Build_Tool)'Length > 0
        and then Output_Capture_Limit_Label (State.Output_Capture_Limit)'Length > 0;
   end Assert_Build_Request_Is_Structured;

   function Assert_Build_Request_Options_Are_Candidate_Specific
     (State : Public_Build_UI_State) return Boolean
   is
      Rows : constant Build_UI_Request_Option_Row_Vector := Option_Rows (State);
   begin
      if Rows.Length = 0 then
         return False;
      end if;
      if State.Option_Warnings_As_Errors or else State.Option_Force_Rebuild then
         return False;
      elsif Validate_Build_UI_State (State) = Build_UI_Rejected_Unsupported_Request_Option then
         return False;
      elsif State.Selected_Build_Tool = Build_UI_Alire then
         return not State.Option_Verbose_Output
           and then not State.Option_Keep_Going;
      elsif State.Selected_Build_Tool = Build_UI_GPRbuild then
         return State.Candidate_Applied_To_Request;
      else
         return not State.Candidate_Applied_To_Request;
      end if;
   end Assert_Build_Request_Options_Are_Candidate_Specific;

   function Assert_Build_Request_Preview_Matches_Tokens
     (Snapshot : Build_UI_Render_Snapshot) return Boolean
   is
   begin
      return Length (Snapshot.Request_Preview.Tool_Kind_Label) > 0
        and then Length (Snapshot.Request_Preview.Working_Context_Label) > 0
        and then Length (Snapshot.Request_Preview.Build_Mode_Label) > 0
        and then Length (Snapshot.Request_Preview.Diagnostics_Label) > 0
        and then Length (Snapshot.Request_Preview.Output_Capture_Limit_Label) > 0
        and then Natural (Snapshot.Request_Preview.Request_Option_Rows.Length) >= 3;
   end Assert_Build_Request_Preview_Matches_Tokens;

   function Assert_Build_Consent_Tied_To_Request_Identity
     (State : Public_Build_UI_State) return Boolean
   is
   begin
      return (if State.Consent_Acknowledged then
                 To_String (State.Consent_Request_Identity) =
                   Current_Request_Identity (State)
              else
                 Length (State.Consent_Request_Identity) = 0);
   end Assert_Build_Consent_Tied_To_Request_Identity;

   function Assert_Build_Request_State_Not_Persisted
     (State : Public_Build_UI_State) return Boolean
   is
   begin
      return Assert_Build_UI_State_Is_Transient (State)
        and then not Has_Remembered_Consent_Field (State)
        and then not Has_Candidate_Execution_Field (State);
   end Assert_Build_Request_State_Not_Persisted;

   function Assert_Build_Request_Configuration_Coherent
     (State   : Public_Build_UI_State;
      Summary : Editor.Build_Result_Summary.Latest_Build_Result_Summary;
      Details : Editor.Build_Output_Details.Latest_Build_Output_Details)
      return Boolean
   is
      Snapshot : constant Build_UI_Render_Snapshot :=
        Build_Render_Snapshot (State, Summary, Details);
   begin
      return Assert_Build_Request_Is_Structured (State)
        and then Assert_Build_Request_Options_Are_Candidate_Specific (State)
        and then Assert_Build_Request_Preview_Matches_Tokens (Snapshot)
        and then Assert_Build_Consent_Tied_To_Request_Identity (State)
        and then Assert_Build_Request_State_Not_Persisted (State)
        and then Assert_Public_Build_Result_Output_UI_Coherent
          (State, Summary, Details);
   end Assert_Build_Request_Configuration_Coherent;

end Editor.Build_UI;
