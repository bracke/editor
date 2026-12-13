with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Command_Kinds;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Classification;
with Editor.Commands.Descriptors; use Editor.Commands.Descriptors;
with Editor.Commands.Editing_Ids;
with Editor.Commands.Navigation_Ids;
with Editor.Commands.Stable_Names;
with Editor.Localization;

package body Editor.Commands.Category_Metadata is

   use type Editor.Commands.Descriptors.Command_Category;
   use type Editor.Commands.Descriptors.Command_Visibility;

   function Category
     (Id : Command_Id) return Editor.Commands.Descriptors.Command_Category
   is
   begin
      return Descriptor (Id).Category;
   end Category;

   function Category_Label
     (Category : Editor.Commands.Descriptors.Command_Category) return String
   is
      use all type Editor.Commands.Descriptors.Command_Category;
   begin
      case Category is
         when File_Category =>
            return Localization.Text ("ui.file");
         when Project_Category =>
            return Localization.Text ("ui.project");
         when Edit_Category =>
            return Localization.Text ("ui.edit");
         when Selection_Category =>
            return Localization.Text ("ui.selection");
         when Navigation_Category =>
            return Localization.Text ("ui.navigation");
         when Search_Category =>
            return Localization.Text ("ui.search");
         when Panel_Category =>
            return Localization.Text ("ui.panels");
         when View_Category =>
            return Localization.Text ("ui.view");
         when Diagnostics_Category =>
            return Localization.Text ("ui.diagnostics");
         when Bookmarks_Category =>
            return Localization.Text ("ui.bookmarks");
         when Overlay_Category =>
            return Localization.Text ("ui.overlays");
         when Message_Category =>
            return Localization.Text ("ui.messages");
         when Theme_Category =>
            return Localization.Text ("ui.theme");
         when Settings_Category =>
            return Localization.Text ("ui.settings");
         when Workspace_Category =>
            return Localization.Text ("ui.workspace");
         when Internal_Category =>
            return Localization.Text ("ui.internal");
      end case;
   end Category_Label;

   function Discoverability_Category_Label
     (Id : Command_Id) return String
   is
      Stable : constant String := Stable_Names.Stable_Command_Name (Id);
   begin
      if Ada.Strings.Fixed.Index (Stable, "build.") = Stable'First then
         return Localization.Text ("ui.build");
      elsif Ada.Strings.Fixed.Index (Stable, "recent-projects.") = Stable'First then
         return Localization.Text ("ui.recent_projects");
      elsif Ada.Strings.Fixed.Index (Stable, "file-tree.") = Stable'First then
         return Localization.Text ("ui.file_tree");
      elsif Ada.Strings.Fixed.Index (Stable, "outline.") = Stable'First then
         return Localization.Text ("ui.outline");
      elsif Ada.Strings.Fixed.Index (Stable, "semantic.") = Stable'First
        or else Ada.Strings.Fixed.Index (Stable, "language.index.") = Stable'First
      then
         return Localization.Text ("ui.language");
      elsif Ada.Strings.Fixed.Index (Stable, "buffer-switcher.") = Stable'First
        or else Stable = "switch-buffer"
      then
         return Localization.Text ("ui.buffers");
      elsif Ada.Strings.Fixed.Index (Stable, "keybindings.") = Stable'First
        or else Ada.Strings.Fixed.Index (Stable, "keybinding.") = Stable'First
      then
         return Localization.Text ("ui.keybindings");
      elsif Ada.Strings.Fixed.Index (Stable, "command-palette.") = Stable'First
        or else Stable = "open-command-palette"
      then
         return Localization.Text ("ui.command_palette");
      else
         return Category_Label (Descriptor (Id).Category);
      end if;
   end Discoverability_Category_Label;

   function Classification_Label
     (Id : Command_Id) return String
   is
      Result : Unbounded_String := Null_Unbounded_String;

      procedure Add (Text : String) is
      begin
         if Length (Result) > 0 then
            Result := Result & ", ";
         end if;
         Result := Result & Text;
      end Add;
   begin
      if Editor.Commands.Classification.Is_Destructive_Command (Id) then
         Add ("destructive");
      end if;
      if Editor.Commands.Classification.Is_Lifecycle_Command (Id) then
         Add ("lifecycle");
      end if;
      if Editor.Commands.Classification.Is_Configuration_Command (Id) then
         Add ("configuration");
      end if;
      if Editor.Commands.Navigation_Ids.Is_Navigation_Command (Id) then
         Add ("navigation");
      end if;
      if Editor.Commands.Classification.Is_Search_Command (Id) then
         Add ("search");
      end if;
      if Editor.Commands.Classification.Is_Panel_Focus_Command (Id) then
         Add ("panel");
      end if;
      if Editor.Commands.Editing_Ids.Is_Editing_Command (Id) then
         Add ("editing");
      end if;
      if Descriptor (Id).Visibility = Hidden_Command
        or else Descriptor (Id).Category = Internal_Category
      then
         Add ("internal");
      end if;
      if not Editor.Commands.Classification.Is_Bindable_Command (Id) then
         Add ("non-bindable");
      end if;
      if Length (Result) = 0 then
         Add ("command");
      end if;
      return To_String (Result);
   end Classification_Label;

   function Surface_Relevance_Label
     (Id : Command_Id) return String
   is
      Stable : constant String := Stable_Names.Stable_Command_Name (Id);
   begin
      if Stable'Length = 0 then
         return "";
      elsif Ada.Strings.Fixed.Index (Stable, "file-tree.") = Stable'First then
         return Localization.Text ("ui.file_tree");
      elsif Ada.Strings.Fixed.Index (Stable, "diagnostics.") = Stable'First
        or else Ada.Strings.Fixed.Index (Stable, "problems.") = Stable'First
      then
         return Localization.Text ("ui.diagnostics");
      elsif Ada.Strings.Fixed.Index (Stable, "build.") = Stable'First then
         return Localization.Text ("ui.build");
      elsif Ada.Strings.Fixed.Index (Stable, "project-search.") = Stable'First
        or else Ada.Strings.Fixed.Index (Stable, "search-results.") = Stable'First
      then
         return Localization.Text ("ui.project_search");
      elsif Ada.Strings.Fixed.Index (Stable, "outline.") = Stable'First then
         return Localization.Text ("ui.outline");
      elsif Ada.Strings.Fixed.Index (Stable, "semantic.") = Stable'First
        or else Ada.Strings.Fixed.Index (Stable, "language.index.") = Stable'First
      then
         return Localization.Text ("ui.language");
      elsif Ada.Strings.Fixed.Index (Stable, "quick-open.") = Stable'First then
         return Localization.Text ("ui.quick_open");
      elsif Ada.Strings.Fixed.Index (Stable, "recent-projects.") = Stable'First then
         return Localization.Text ("ui.recent_projects");
      elsif Ada.Strings.Fixed.Index (Stable, "buffer-switcher.") = Stable'First
        or else Stable = "switch-buffer"
      then
         return Localization.Text ("ui.buffers");
      elsif Ada.Strings.Fixed.Index (Stable, "command-palette.") = Stable'First
        or else Stable = "open-command-palette"
      then
         return Localization.Text ("ui.command_palette");
      elsif Ada.Strings.Fixed.Index (Stable, "keybindings.") = Stable'First
        or else Stable = "keybinding.validate"
      then
         return Localization.Text ("ui.keybindings");
      else
         return "";
      end if;
   end Surface_Relevance_Label;

   function Guard_Label
     (Id : Command_Id) return String
   is
      Result : Unbounded_String := Null_Unbounded_String;

      procedure Add (Text : String) is
      begin
         if Length (Result) > 0 then
            Result := Result & ", ";
         end if;
         Result := Result & Text;
      end Add;
   begin
      if Editor.Commands.Classification.Is_Destructive_Command (Id) then
         Add (Localization.Text ("ui.category_metadata.dirty_file_protection_retained"));
      end if;
      if Editor.Commands.Classification.Is_Lifecycle_Command (Id) then
         Add (Localization.Text ("ui.category_metadata.project_file_safety_retained"));
      end if;
      if Editor.Commands.Classification.Is_Configuration_Command (Id) then
         Add (Localization.Text ("ui.configuration_safety_check_retained"));
      end if;
      if not Editor.Commands.Classification.Is_Bindable_Command (Id) then
         Add (Localization.Text ("ui.not_keybindable"));
      end if;
      if Length (Result) = 0 then
         Add (Localization.Text ("ui.no_special_safety_check"));
      end if;
      return To_String (Result);
   end Guard_Label;

end Editor.Commands.Category_Metadata;
