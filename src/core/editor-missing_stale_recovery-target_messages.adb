with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Workflow_Messages;
with Editor.Path_Helpers;
with Hostkit.Host;
with Editor.Localization;

package body Editor.Missing_Stale_Recovery.Target_Messages is

   use type Ada.Directories.File_Kind;

   function Trim (Text : String) return String is
   begin
      return Ada.Strings.Fixed.Trim (Text, Ada.Strings.Both);
   end Trim;

   function Make
     (Surface : Target_Surface;
      State   : Target_Availability_State;
      Path    : String := "";
      Line    : Natural := 0;
      Column  : Natural := 0) return Target_Validation_Result
   is
   begin
      return
        (State   => State,
         Surface => Surface,
         Path    => To_Unbounded_String (Path),
         Line    => Line,
         Column  => Column);
   end Make;

   function Exists (Path : String) return Boolean is
   begin
      return Trim (Path)'Length > 0 and then Ada.Directories.Exists (Path);
   exception
      when others =>
         return False;
   end Exists;

   function Is_Directory (Path : String) return Boolean is
   begin
      return Exists (Path) and then Ada.Directories.Kind (Path) = Ada.Directories.Directory;
   exception
      when others =>
         return False;
   end Is_Directory;

   function Is_Ordinary_File (Path : String) return Boolean is
   begin
      return Exists (Path) and then Ada.Directories.Kind (Path) = Ada.Directories.Ordinary_File;
   exception
      when others =>
         return False;
   end Is_Ordinary_File;

   function Canonical (Path : String) return String is
   begin
      if Trim (Path)'Length = 0 then
         return "";
      elsif Exists (Path) then
         return Ada.Directories.Full_Name (Path);
      else
         return Ada.Directories.Full_Name (Ada.Directories.Containing_Directory (Path))
           & "/" & Ada.Directories.Simple_Name (Path);
      end if;
   exception
      when others =>
         return Path;
   end Canonical;

   function Is_Inside_Project (Project_Root : String; Path : String) return Boolean is
      use type Hostkit.Host.Kind;
      --  Compare in a host-appropriate form: separators folded to '/' (Canonical
      --  returns Full_Name, which is all backslashes on Windows, and the
      --  boundary test below is written for '/'), and case-folded on Windows,
      --  whose filesystem is case-insensitive. Without this every in-project
      --  file read as "outside the project" on Windows and the target
      --  validation returned Outside_Project instead of missing/stale/available.
      Fold : constant Boolean := Hostkit.Host.Current = Hostkit.Host.Windows;
      Root : constant String :=
        Editor.Path_Helpers.Normalize_For_Compare
          (Canonical (Project_Root), Strip_Trailing => True, Lowercase => Fold);
      Item : constant String :=
        Editor.Path_Helpers.Normalize_For_Compare
          (Canonical (Path), Strip_Trailing => True, Lowercase => Fold);
   begin
      if Trim (Project_Root)'Length = 0 then
         return True;
      elsif Root'Length = 0 or else Item'Length < Root'Length then
         return False;
      elsif Item (Item'First .. Item'First + Root'Length - 1) /= Root then
         return False;
      elsif Item'Length = Root'Length then
         return True;
      else
         return Item (Item'First + Root'Length) = '/';
      end if;
   exception
      when others =>
         return False;
   end Is_Inside_Project;

   function Label (State : Target_Availability_State) return String is
   begin
      case State is
         when Target_Available            => return "target available";
         when Target_Missing              => return "target missing";
         when Target_Parent_Directory_Missing => return "parent directory missing";
         when Target_Unreadable           => return "target unreadable";
         when Target_Unwritable           => return "target unwritable";
         when Target_Outside_Project      => return Localization.Text ("ui.target_outside_project_2");
         when Target_Stale                => return "target stale";
         when Target_Line_Out_Of_Range    => return "target line out of range";
         when Target_Column_Out_Of_Range  => return "target column out of range";
         when Target_Source_Less          => return "target source-less";
         when Target_Refresh_Required     => return Localization.Text ("ui.refresh_required");
         when Target_Reload_Required      => return "reload required";
         when Target_Working_Directory_Missing => return "working directory missing";
         when Target_Candidate_Stale      => return "candidate stale";
         when Target_Preview_Stale        => return "preview stale";
         when Target_No_Result_Selected   => return "no result selected";
         when Target_No_Diagnostic_Selected => return "no diagnostic selected";
         when Target_No_Build_Candidate_Selected => return "no build candidate selected";
         when Target_Command_Pending      => return "command unavailable while confirmation is pending";
      end case;
   end Label;

   function Availability_Reason (State : Target_Availability_State) return String is
   begin
      case State is
         when Target_Available           => return Localization.Text ("ui.available");
         when Target_Missing             => return Localization.Text ("ui.target_no_longer_exists_sentence");
         when Target_Parent_Directory_Missing => return
           Localization.Text ("ui.parent_directory_is_unavailable_sentence");
         when Target_Unreadable          => return Localization.Text ("ui.file_is_not_readable_sentence");
         when Target_Unwritable          => return Localization.Text ("ui.file_is_not_writable_sentence");
         when Target_Outside_Project     => return
           Localization.Text ("ui.target_is_outside_the_current_project_sentence");
         when Target_Stale               => return Editor.Commands.Workflow_Messages.Reason_Target_Stale;
         when Target_Line_Out_Of_Range   => return Localization.Text ("ui.target_line_is_unavailable_sentence");
         when Target_Column_Out_Of_Range => return Localization.Text ("ui.target_column_is_unavailable");
         when Target_Source_Less         => return
           Localization.Text ("ui.selected_diagnostic_has_no_source_target_sentence");
         when Target_Refresh_Required    => return Localization.Text ("ui.refresh_required_2");
         when Target_Reload_Required     => return Localization.Text ("ui.reload_required");
         when Target_Working_Directory_Missing => return
           Localization.Text ("ui.build_working_directory_is_unavailable_sentence");
         when Target_Candidate_Stale     => return Localization.Text ("ui.selected_build_candidate_is_stale_sentence");
         when Target_Preview_Stale       => return Localization.Text ("ui.replace_preview_is_stale_rerun_search");
         when Target_No_Result_Selected  => return Localization.Text ("ui.no_result_selected_sentence");
         when Target_No_Diagnostic_Selected => return Localization.Text ("ui.no_diagnostic_selected_sentence");
         when Target_No_Build_Candidate_Selected => return
           Localization.Text ("ui.no_build_candidate_selected_sentence");
         when Target_Command_Pending     => return
           Localization.Text ("ui.command_unavailable_while_confirmation_is_pending_sentence");
      end case;
   end Availability_Reason;

   function Surface_Label (Surface : Target_Surface) return String is
   begin
      case Surface is
         when Workspace_Surface       => return Localization.Text ("ui.workspace");
         when Recent_Project_Surface  => return Localization.Text ("ui.recent_project");
         when Buffer_Surface          => return Localization.Text ("ui.missing_stale_recovery.surface_buffer");
         when File_Tree_Surface       => return Localization.Text ("ui.file_tree");
         when Quick_Open_Surface      => return Localization.Text ("ui.quick_open");
         when Project_Search_Surface  => return Localization.Text ("ui.project_search");
         when Replace_Preview_Surface => return Localization.Text ("ui.replace_preview");
         when Outline_Surface         => return Localization.Text ("ui.outline");
         when Diagnostics_Surface     => return Localization.Text ("ui.diagnostics");
         when Build_Surface           => return Localization.Text ("ui.build");
      end case;
   end Surface_Label;

   function Outcome_Label (Result : Target_Validation_Result) return String is
   begin
      if Result.State = Target_Available then
         return Localization.Text ("ui.tpl.target_available", "surface_label", Surface_Label (Result.Surface));
      else
         return Surface_Label (Result.Surface) & ": " & Availability_Reason (Result.State);
      end if;
   end Outcome_Label;

   function Target_Outcome_Message (Result : Target_Validation_Result) return String is
   begin
      if Result.State = Target_Available then
         return Localization.Text ("ui.tpl.target_available", "surface_label", Surface_Label (Result.Surface));
      end if;

      case Result.Surface is
         when Workspace_Surface =>
            if Result.State = Target_Missing then
               return Localization.Text ("ui.workspace_project_path_unavailable");
            else
               return Localization.Text ("ui.unsupported_or_stale_workspace_entries_ignored");
            end if;
         when Recent_Project_Surface =>
            if Result.State = Target_Missing then
               return Localization.Text ("ui.recent_project_path_no_longer_exists_sentence");
            else
               return Outcome_Label (Result);
            end if;
         when Buffer_Surface =>
            case Result.State is
               when Target_Missing => return Localization.Text ("ui.backing_file_missing_sentence");
               when Target_Parent_Directory_Missing => return
                 Localization.Text ("ui.parent_directory_is_unavailable_sentence");
               when Target_Unreadable => return Localization.Text ("ui.file_is_not_readable_sentence");
               when Target_Unwritable => return Localization.Text ("ui.file_is_not_writable_sentence");
               when Target_Reload_Required => return Localization.Text ("ui.reload_required");
               when others => return Outcome_Label (Result);
            end case;
         when File_Tree_Surface =>
            case Result.State is
               when Target_Missing => return Localization.Text ("ui.file_tree_target_no_longer_exists");
               when Target_Stale => return Localization.Text ("ui.selected_file_tree_node_is_stale");
               when Target_Refresh_Required => return Localization.Text ("ui.file_tree_refresh_required_sentence");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Quick_Open_Surface =>
            case Result.State is
               when Target_Stale => return Localization.Text ("ui.quick_open_result_is_stale_sentence");
               when Target_No_Result_Selected => return Localization.Text ("ui.no_quick_open_result_selected_sentence");
               when Target_Missing => return Localization.Text ("ui.file_no_longer_exists_sentence");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Project_Search_Surface =>
            case Result.State is
               when Target_Stale => return Localization.Text ("ui.search_result_is_stale");
               when Target_No_Result_Selected => return Localization.Text ("ui.no_result_selected_sentence");
               when Target_Missing => return Localization.Text ("ui.search_target_no_longer_exists_sentence");
               when Target_Line_Out_Of_Range => return
                 Localization.Text ("ui.search_target_line_is_unavailable_sentence");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Replace_Preview_Surface =>
            case Result.State is
               when Target_Preview_Stale | Target_Stale => return
                 Localization.Text ("ui.replace_preview_is_stale_rerun_search");
               when Target_No_Result_Selected => return Localization.Text ("ui.no_result_selected_sentence");
               when Target_Missing => return Localization.Text ("ui.search_target_no_longer_exists_sentence");
               when Target_Line_Out_Of_Range => return
                 Localization.Text ("ui.search_target_line_is_unavailable_sentence");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Outline_Surface =>
            case Result.State is
               when Target_Refresh_Required => return
                 Localization.Text ("ui.outline_is_stale_refresh_required_sentence");
               when Target_Stale => return Localization.Text ("ui.outline_belongs_to_another_buffer");
               when Target_Line_Out_Of_Range | Target_Column_Out_Of_Range => return
                 Localization.Text ("ui.outline_target_unavailable_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Diagnostics_Surface =>
            case Result.State is
               when Target_Source_Less => return
                 Localization.Text ("ui.selected_diagnostic_has_no_source_target_sentence");
               when Target_No_Diagnostic_Selected => return Localization.Text ("ui.no_diagnostic_selected_sentence");
               when Target_Missing => return Localization.Text ("ui.diagnostic_target_file_is_unavailable_sentence");
               when Target_Line_Out_Of_Range | Target_Column_Out_Of_Range => return
                 Localization.Text ("ui.diagnostic_target_line_is_unavailable_sentence");
               when Target_Stale => return Localization.Text ("ui.diagnostic_may_be_stale");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when others => return Outcome_Label (Result);
            end case;
         when Build_Surface =>
            case Result.State is
               when Target_Candidate_Stale => return
                 Localization.Text ("ui.selected_build_candidate_is_stale_sentence");
               when Target_No_Build_Candidate_Selected => return
                 Localization.Text ("ui.no_build_candidate_selected_sentence");
               when Target_Working_Directory_Missing => return
                 Localization.Text ("ui.build_working_directory_is_unavailable_sentence");
               when Target_Missing => return Localization.Text ("ui.build_candidate_file_no_longer_exists_sentence");
               when Target_Outside_Project => return
                 Localization.Text ("ui.target_is_outside_the_current_project_sentence");
               when Target_Refresh_Required => return Localization.Text ("ui.refresh_build_candidates_sentence");
               when others => return Outcome_Label (Result);
            end case;
      end case;
   end Target_Outcome_Message;

   function Render_Marker_Label (Result : Target_Validation_Result) return String is
   begin
      if Result.State = Target_Available then
         return "";
      else
         return Label (Result.State);
      end if;
   end Render_Marker_Label;

   function Workspace_Recovery_Message (Summary : Workspace_Recovery_Summary) return String is
   begin
      if Summary.Fabricated_Project or else Summary.Fabricated_Buffer then
         return Localization.Text ("ui.workspace_load_rejected_fabricated_state");
      elsif Summary.Project_Missing then
         return Localization.Text ("ui.workspace_project_path_unavailable");
      elsif Summary.Missing_Open_Files > 0 and then Summary.Active_File_Missing then
         return Localization.Text ("ui.some_workspace_files_could_not_be_reopened_active_file_could");
      elsif Summary.Missing_Open_Files > 0 then
         return Localization.Text ("ui.some_workspace_files_could_not_be_reopened");
      elsif Summary.Active_File_Missing then
         return Localization.Text ("ui.active_file_could_not_be_restored");
      elsif Summary.Ignored_Expanded_Paths > 0 or else Summary.Invalid_Caret_Targets > 0 then
         return Localization.Text ("ui.unsupported_or_stale_workspace_entries_ignored");
      else
         return Localization.Text ("ui.workspace_references_available");
      end if;
   end Workspace_Recovery_Message;

   function Recent_Project_Recovery_Message
     (Missing_Count : Natural; Removed_Count : Natural) return String
   is
   begin
      if Removed_Count > 0 then
         return Localization.Text ("ui.removed_unavailable_recent_project");
      elsif Missing_Count > 0 then
         return Localization.Text ("ui.recent_project_path_no_longer_exists_sentence");
      else
         return Localization.Text ("ui.no_unavailable_recent_projects_sentence");
      end if;
   end Recent_Project_Recovery_Message;

end Editor.Missing_Stale_Recovery.Target_Messages;
