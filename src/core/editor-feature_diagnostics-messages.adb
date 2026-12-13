with Editor.Localization;
package body Editor.Feature_Diagnostics.Messages is

   function Message_Diagnostics_Shown return String is
   begin
      return Localization.Text ("ui.diagnostics_shown_sentence");
   end Message_Diagnostics_Shown;

   function Message_Diagnostics_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostics_cleared_sentence");
   end Message_Diagnostics_Cleared;

   function Message_No_Diagnostics return String is
   begin
      return Localization.Text ("ui.no_diagnostics_sentence");
   end Message_No_Diagnostics;

   function Message_No_Target return String is
   begin
      return Localization.Text ("ui.selected_diagnostic_has_no_source_target_sentence");
   end Message_No_Target;

   function Message_Target_Unavailable return String is
   begin
      return Localization.Text ("ui.diagnostic_target_file_is_unavailable_sentence");
   end Message_Target_Unavailable;

   function Message_Diagnostic_Added return String is
   begin
      return Localization.Text ("ui.diagnostic_added");
   end Message_Diagnostic_Added;

   function Message_No_Selected_Diagnostic return String is
   begin
      return Localization.Text ("ui.no_diagnostic_selected");
   end Message_No_Selected_Diagnostic;

   function Message_No_Visible_Diagnostic return String is
   begin
      return Localization.Text ("ui.no_diagnostics_match_the_current_filter");
   end Message_No_Visible_Diagnostic;

   function Message_Selected_Diagnostic_Cleared return String is
   begin
      return Localization.Text ("ui.selected_diagnostic_cleared");
   end Message_Selected_Diagnostic_Cleared;

   function Message_Selected_Diagnostic_Copied return String is
   begin
      return Localization.Text ("ui.selected_diagnostic_copied");
   end Message_Selected_Diagnostic_Copied;

   function Message_Info_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostic_info_note_rows_cleared");
   end Message_Info_Cleared;

   function Message_Warnings_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostics_warnings_cleared");
   end Message_Warnings_Cleared;

   function Message_Errors_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostics_errors_cleared");
   end Message_Errors_Cleared;

   function Message_Filter_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostics_filter_cleared");
   end Message_Filter_Cleared;

   function Message_No_Filter_Active return String is
   begin
      return Localization.Text ("ui.no_filter_is_active");
   end Message_No_Filter_Active;

   function Message_All_Diagnostics_Shown return String is
   begin
      return Localization.Text ("ui.diagnostics_all_diagnostics_shown");
   end Message_All_Diagnostics_Shown;

   function Message_Info_Hidden return String is
   begin
      return Localization.Text ("ui.diagnostics_info_hidden");
   end Message_Info_Hidden;

   function Message_Info_Shown return String is
   begin
      return Localization.Text ("ui.diagnostics_info_shown");
   end Message_Info_Shown;

   function Message_Warnings_Hidden return String is
   begin
      return Localization.Text ("ui.diagnostics_warnings_hidden");
   end Message_Warnings_Hidden;

   function Message_Warnings_Shown return String is
   begin
      return Localization.Text ("ui.diagnostics_warnings_shown");
   end Message_Warnings_Shown;

   function Message_Errors_Hidden return String is
   begin
      return Localization.Text ("ui.diagnostics_errors_hidden");
   end Message_Errors_Hidden;

   function Message_Errors_Shown return String is
   begin
      return Localization.Text ("ui.diagnostics_errors_shown");
   end Message_Errors_Shown;

   function Message_No_Info_Diagnostics return String is
   begin
      return Localization.Text ("ui.no_info_or_note_diagnostics");
   end Message_No_Info_Diagnostics;

   function Message_No_Warning_Diagnostics return String is
   begin
      return Localization.Text ("ui.no_warning_diagnostics");
   end Message_No_Warning_Diagnostics;

   function Message_No_Error_Diagnostics return String is
   begin
      return Localization.Text ("ui.no_error_diagnostics");
   end Message_No_Error_Diagnostics;

   function Message_No_Build_Diagnostics return String is
   begin
      return Localization.Text ("ui.no_build_diagnostics");
   end Message_No_Build_Diagnostics;

   function Message_Build_Diagnostics_Cleared return String is
   begin
      return Localization.Text ("ui.diagnostics_build_diagnostics_cleared");
   end Message_Build_Diagnostics_Cleared;

   function Message_Filter_Errors return String is
   begin
      return Localization.Text ("ui.diagnostics_errors_only");
   end Message_Filter_Errors;

   function Message_Filter_Warnings return String is
   begin
      return Localization.Text ("ui.diagnostics_warnings_only");
   end Message_Filter_Warnings;

   function Message_Filter_Info_Notes return String is
   begin
      return Localization.Text ("ui.diagnostics_info_and_notes_only");
   end Message_Filter_Info_Notes;

   function Message_Filter_Selected_Source return String is
   begin
      return Localization.Text ("ui.diagnostics_selected_source_only");
   end Message_Filter_Selected_Source;

   function Message_Filter_Selected_Source_Unavailable return String is
   begin
      return Localization.Text ("ui.selected_diagnostic_has_no_source_label");
   end Message_Filter_Selected_Source_Unavailable;

   function Message_Filter_Build return String is
   begin
      return Localization.Text ("ui.diagnostics_build_producer_only");
   end Message_Filter_Build;

   function Message_Source_Hidden
     (Source_Kind : Diagnostic_Source_Kind) return String
   is
   begin
      return Localization.Text
               ("ui.tpl.diagnostics_hidden", "source_kind_label_for_display",
                Source_Kind_Label_For_Display (Source_Kind));
   end Message_Source_Hidden;

   function Message_Source_Shown
     (Source_Kind : Diagnostic_Source_Kind) return String
   is
   begin
      return Localization.Text
               ("ui.tpl.diagnostics_shown", "source_kind_label_for_display",
                Source_Kind_Label_For_Display (Source_Kind));
   end Message_Source_Shown;

end Editor.Feature_Diagnostics.Messages;
