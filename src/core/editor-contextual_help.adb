with Editor.Interface_Text;
with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Editor.Commands.Classification;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Build_Terminal_Ids;
with Editor.Keybindings;
with Editor.Localization;

package body Editor.Contextual_Help is

   use type Editor.Feature_Panel.Feature_Panel_Row_Kind;

   function Truncate
     (Text        : String;
      Max_Columns : Natural) return String
   is
      Ellipsis : constant String := "...";
   begin
      if Max_Columns = 0 then
         return "";
      elsif Editor.Interface_Text.Columns (Text) <= Max_Columns then
         return Text;
      elsif Max_Columns <= 3 then
         return Editor.Interface_Text.Head (Text, Max_Columns);
      else
         return Editor.Interface_Text.Head (Text, Max_Columns - 3) & Ellipsis;
      end if;
   end Truncate;

   function Shortcut_Text
     (Command        : Editor.Command_Ids.Command_Id;
      Show_Shortcuts : Boolean) return String
   is
      Info : Editor.Keybindings.Command_Keybinding_Info;
   begin
      if not Show_Shortcuts
        or else not Editor.Commands.Classification.Is_Bindable_Command (Command)
        or else Editor.Commands.Build_Terminal_Ids.Is_Internal_Build_Test_Seam_Command (Command)
        or else Editor.Commands.Build_Terminal_Ids.Is_Public_Build_Command (Command)
      then
         return "";
      end if;

      Info := Editor.Keybindings.Primary_Binding_For_Command (Command);
      if Info.Has_Binding then
         return Ada.Strings.Unbounded.To_String (Info.Display);
      end if;
      return "";
   end Shortcut_Text;

   function With_Shortcut
     (Text           : String;
      Command        : Editor.Command_Ids.Command_Id;
      Show_Shortcuts : Boolean) return String
   is
      Shortcut : constant String := Shortcut_Text (Command, Show_Shortcuts);
   begin
      if Shortcut'Length = 0 then
         return Text;
      else
         return Text & " [" & Shortcut & "]";
      end if;
   end With_Shortcut;

   function Empty_Messages_Detail return String is
   begin
      return Localization.Text ("ui.command_feedback_appears_here_nothing_to_clear");
   end Empty_Messages_Detail;

   function Empty_Diagnostics_Detail return String is
   begin
      return Localization.Text ("ui.diagnostics_appear_here_nothing_to_navigate");
   end Empty_Diagnostics_Detail;

   function Empty_Search_Results_Detail
     (Has_Query : Boolean) return String
   is
   begin
      if Has_Query then
         return Localization.Text ("ui.no_matches_in_the_active_buffer");
      else
         return Localization.Text ("ui.search_the_active_buffer_to_list_matches_here");
      end if;
   end Empty_Search_Results_Detail;

   function Empty_Outline_Detail
     (Has_Active_Buffer : Boolean := True) return String
   is
   begin
      if Has_Active_Buffer then
         return Localization.Text ("ui.refresh_the_active_buffer_outline_to_list_symbols_here");
      else
         return Localization.Text ("ui.open_a_buffer_before_refreshing_the_outline");
      end if;
   end Empty_Outline_Detail;

   function Empty_File_Tree_Text
     (Has_Project : Boolean) return String
   is
   begin
      if Has_Project then
         return Localization.Text ("ui.no_project_files");
      else
         return Localization.Text ("ui.open_a_project_to_show_files");
      end if;
   end Empty_File_Tree_Text;

   function Empty_Open_Buffers_Text return String is
   begin
      return Localization.Text ("ui.no_open_buffers");
   end Empty_Open_Buffers_Text;

   function Command_Palette_No_Match_Detail
     (Query_Is_Empty : Boolean) return String
   is
   begin
      if Query_Is_Empty then
         return Localization.Text ("ui.open_a_file_or_project_to_make_more_commands_available");
      else
         return Localization.Text ("ui.clear_the_query_to_show_available_commands");
      end if;
   end Command_Palette_No_Match_Detail;

   function Focus_Hint
     (Focus_Label    : String;
      Show_Shortcuts : Boolean) return String
   is
      --  The focus as its English label names it, whatever the locale shows.
      English : constant String := Localization.English_Of (Focus_Label);
   begin
      if English = "Command Palette" then
         return Keyboard_Action_Hint (Focus_Label, Show_Shortcuts);
      elsif English = "Feature Panel" then
         return Keyboard_Action_Hint (Focus_Label, Show_Shortcuts);
      elsif English = "File Tree" then
         return Keyboard_Action_Hint (Focus_Label, Show_Shortcuts);
      elsif English = "Search Results" then
         return Keyboard_Action_Hint (Focus_Label, Show_Shortcuts);
      elsif English = "Problems" then
         return Keyboard_Action_Hint (Focus_Label, Show_Shortcuts);
      elsif English = "Quick Open" then
         return Localization.Text ("ui.contextual_help.hint_quick_open");
      elsif English = "Find" then
         return Localization.Text ("ui.contextual_help.hint_find");
      elsif English = "Project Search" then
         return Localization.Text ("ui.contextual_help.hint_project_search");
      elsif English = "Search Query" then
         return Localization.Text ("ui.contextual_help.hint_search_query");
      elsif English = "Outline Filter" then
         return Localization.Text ("ui.contextual_help.hint_outline_filter");
      elsif English = "Settings Input" then
         return Localization.Text ("ui.contextual_help.hint_settings_input");
      elsif English = "Keybinding Input" then
         return Localization.Text ("ui.contextual_help.hint_keybinding_input");
      elsif English = "Editor" then
         return With_Shortcut
           (Localization.Text ("ui.editor_focus"), Editor.Command_Ids.Command_Open_Command_Palette,
            Show_Shortcuts);
      else
         return "";
      end if;
   end Focus_Hint;

   function Keyboard_Action_Hint
     (Focus_Label    : String;
      Show_Shortcuts : Boolean) return String
   is
      --  The focus as its English label names it, whatever the locale shows.
      English : constant String := Localization.English_Of (Focus_Label);
      pragma Unreferenced (Show_Shortcuts);
   begin
      if English = "Command Palette" then
         return Localization.Text ("ui.type_to_filter_enter_to_run_esc_to_close");
      elsif English = "Feature Panel" then
         return Localization.Text ("ui.up_down_to_move_enter_to_open_esc_to_editor");
      elsif English = "File Tree" then
         return Localization.Text ("ui.up_down_to_move_enter_to_open_esc_to_editor");
      elsif English = "Search Results" then
         return Localization.Text ("ui.up_down_to_move_enter_to_open_esc_to_editor");
      elsif English = "Problems" then
         return Localization.Text ("ui.up_down_to_move_enter_to_open_esc_to_editor");
      else
         return "";
      end if;
   end Keyboard_Action_Hint;

   function Severity_Text
     (Severity : Editor.Feature_Panel.Feature_Row_Severity) return String
   is
   begin
      case Severity is
         when Editor.Feature_Panel.Feature_Row_Info_Severity =>
            return Localization.Text ("ui.info_2");
         when Editor.Feature_Panel.Feature_Row_Warning_Severity =>
            return Localization.Text ("ui.warning_2");
         when Editor.Feature_Panel.Feature_Row_Error_Severity =>
            return Localization.Text ("ui.error_2");
         when Editor.Feature_Panel.Feature_Row_No_Severity =>
            return "";
      end case;
   end Severity_Text;

   function Row_Accessible_Label
     (Row : Editor.Feature_Panel.Feature_Panel_Render_Row) return String
   is
      Label    : constant String := Ada.Strings.Unbounded.To_String (Row.Label);
      Detail   : constant String := Ada.Strings.Unbounded.To_String (Row.Detail);
      Severity : constant String := Severity_Text (Row.Severity);
      Prefix   : constant String :=
        (if Row.Kind = Editor.Feature_Panel.Feature_Row_Header then
            Localization.Text ("ui.contextual_help.prefix_section")
         elsif Row.Kind = Editor.Feature_Panel.Feature_Row_Empty_State then
            Localization.Text ("ui.contextual_help.prefix_empty")
         elsif Severity'Length > 0 then Severity
         elsif Row.Is_Current_Symbol then Localization.Text ("ui.current_symbol")
         else Localization.Text ("ui.contextual_help.prefix_row"));
      Message_Body     : constant String :=
        (if Label'Length > 0 then Label
         elsif Detail'Length > 0 then Detail
         else Localization.Text ("ui.unlabelled_row"));
   begin
      if Detail'Length > 0 and then Detail /= Message_Body then
         return Prefix & ": " & Message_Body & " — " & Detail;
      else
         return Prefix & ": " & Message_Body;
      end if;
   end Row_Accessible_Label;

   function Command_Row_Accessible_Label
     (Label          : String;
      Category_Label : String;
      Description    : String;
      Available      : Boolean;
      Reason         : String) return String
   is
      Base : constant String :=
        (if Label'Length > 0 then Label else Localization.Text ("ui.unnamed_command"));
      Category_Text : constant String :=
        (if Category_Label'Length > 0 then " (" & Category_Label & ")" else "");
      Detail_Text : constant String :=
        (if Available then Description
         elsif Reason'Length > 0 then Reason
         else Localization.Text ("ui.command_not_available_here"));
   begin
      if Detail_Text'Length > 0 then
         return Base & Category_Text & " — " & Detail_Text;
      else
         return Base & Category_Text;
      end if;
   end Command_Row_Accessible_Label;

   function File_Tree_Row_Accessible_Label
     (Display_Label : String;
      Is_Directory  : Boolean;
      Is_Selected   : Boolean) return String
   is
      Name_Text : constant String :=
        (if Display_Label'Length > 0 then Display_Label else Localization.Text ("ui.contextual_help.unnamed"));
      Key : constant String :=
        (if Is_Directory then
           (if Is_Selected then "ui.contextual_help.tree_folder_selected" else "ui.contextual_help.tree_folder")
         else
           (if Is_Selected then "ui.contextual_help.tree_file_selected" else "ui.contextual_help.tree_file"));
   begin
      return Localization.Text (Key, "name", Name_Text);
   end File_Tree_Row_Accessible_Label;

   function Selected_Row_Action_Hint
     (Row            : Editor.Feature_Panel.Feature_Panel_Render_Row;
      Show_Shortcuts : Boolean) return String
   is
      Primary : Unbounded_String := Null_Unbounded_String;
   begin
      if Row.Kind = Editor.Feature_Panel.Feature_Row_Empty_State
        or else not Row.Selectable
      then
         return "";
      elsif Row.Can_Open or else (Row.Activatable and then Row.Has_Target) then
         Primary := To_Unbounded_String
           (With_Shortcut
              (Localization.Text ("ui.enter_opens_selected_row"),
               Editor.Command_Ids.Command_Feature_Panel_Open_Selected,
               Show_Shortcuts));
      elsif Row.Activatable then
         Primary := To_Unbounded_String
           (With_Shortcut
              (Localization.Text ("ui.enter_activates_selected_row"),
               Editor.Command_Ids.Command_Feature_Panel_Open_Selected,
               Show_Shortcuts));
      else
         return Localization.Text ("ui.selected_row_cannot_be_opened_here");
      end if;

      if Row.Can_Copy then
         Append (Primary, ", " & Localization.Text ("ui.contextual_help.copy_available"));
      end if;
      if Row.Can_Clear then
         Append (Primary, ", " & Localization.Text ("ui.contextual_help.clear_available"));
      end if;
      if Row.Can_Reveal then
         Append (Primary, ", " & Localization.Text ("ui.contextual_help.reveal_available"));
      end if;

      return To_String (Primary);
   end Selected_Row_Action_Hint;

   function Command_Row_Action_Hint
     (Command         : Editor.Command_Ids.Command_Id;
      Available       : Boolean;
      Disabled_Reason : String;
      Show_Shortcuts  : Boolean) return String
   is
   begin
      if Available then
         return With_Shortcut
           (Localization.Text ("ui.enter_runs_selected_command"),
            Command,
            Show_Shortcuts);
      elsif Disabled_Reason'Length > 0 then
         return Disabled_Reason;
      else
         return Localization.Text ("ui.command_not_available_here");
      end if;
   end Command_Row_Action_Hint;

   function File_Tree_Row_Action_Hint
     (Is_Directory  : Boolean;
      Is_Expanded   : Boolean;
      Show_Shortcuts : Boolean) return String
   is
      pragma Unreferenced (Show_Shortcuts);
   begin
      if Is_Directory then
         if Is_Expanded then
            return Localization.Text ("ui.enter_collapses_selected_folder");
         else
            return Localization.Text ("ui.enter_expands_selected_folder");
         end if;
      else
         return Localization.Text ("ui.enter_opens_selected_file");
      end if;
   end File_Tree_Row_Action_Hint;

   function Open_Buffer_Row_Action_Hint
     (Is_Active      : Boolean;
      Can_Close      : Boolean;
      Show_Shortcuts : Boolean) return String
   is
      pragma Unreferenced (Show_Shortcuts);
      Hint : Unbounded_String :=
        To_Unbounded_String
          ((if Is_Active then Localization.Text ("ui.enter_keeps_selected_buffer_active")
            else Localization.Text ("ui.enter_activates_selected_buffer")));
   begin
      if Can_Close then
         Append (Hint, ", " & Localization.Text ("ui.contextual_help.close_available"));
      end if;
      return To_String (Hint);
   end Open_Buffer_Row_Action_Hint;

end Editor.Contextual_Help;
