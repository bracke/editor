with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

with Editor.Buffers;
use type Editor.Buffers.Buffer_Id;
with Editor.Executor;
with Editor.Executor.Semantic_Index_Commands;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.File_Tree;
use type Editor.File_Tree.File_Tree_Node_Id;
use type Editor.File_Tree.File_Tree_Scan_Status;
with Editor.File_Tree_View;
with Editor.Focus_Management;
with Editor.Project;
use type Editor.Project.Project_File_Refresh_Status;
with Editor.Executor.Project_Search_Result_Commands;
with Editor.Project_Search;
with Editor.Quick_Open;
with Editor.Render_Cache;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Project_File_Index_Commands is

   function Natural_Image_Trimmed (Value : Natural) return String is
   begin
      return Ada.Strings.Fixed.Trim (Natural'Image (Value), Ada.Strings.Both);
   end Natural_Image_Trimmed;

   function File_Count_Text (Count : Natural) return String is
   begin
      if Count = 1 then
         return "1 file";
      else
         return Localization.Text ("ui.tpl.files", "count", Localization.Number (Count));
      end if;
   end File_Count_Text;

   function Format_Project_File_Refresh_Message
     (Result : Editor.Project.Project_File_Refresh_Result) return String
   is
      Text : Unbounded_String := To_Unbounded_String
        (Localization.Text ("ui.tpl.project_files_refreshed", "file_count_text", File_Count_Text (Result.Total_Count)));
   begin
      if Result.Added_Count > 0 then
         Append (Text, Localization.Text
                         ("ui.tpl.added", "added_count",
                          Localization.Number (Result.Added_Count)));
      end if;
      if Result.Removed_Count > 0 then
         Append (Text, Localization.Text
                         ("ui.tpl.removed_2", "removed_count",
                          Localization.Number (Result.Removed_Count)));
      end if;
      if Result.Ignored_Path_Count > 0 then
         Append
           (Text,
            Localization.Text
              ((if Result.Ignored_Path_Count = 1 then "ui.tpl.excluded_ignored_path" else "ui.tpl.excluded_ignored_paths"),
               "count", Localization.Number (Result.Ignored_Path_Count)));
      end if;
      if Result.Invalid_Ignore_Pattern_Count > 0 then
         Append
           (Text,
            Localization.Text
              ((if Result.Invalid_Ignore_Pattern_Count = 1 then "ui.tpl.ignored_invalid_pattern" else "ui.tpl.ignored_invalid_patterns"),
               "count", Localization.Number (Result.Invalid_Ignore_Pattern_Count)));
      end if;
      if Result.Skipped_Directory_Count > 0 then
         Append
           (Text,
            Localization.Text
              ((if Result.Skipped_Directory_Count = 1 then "ui.tpl.skipped_directory" else "ui.tpl.skipped_directories"),
               "count", Localization.Number (Result.Skipped_Directory_Count)));
      end if;
      return To_String (Text);
   end Format_Project_File_Refresh_Message;

   function Format_Project_File_Summary_Message
     (S : Editor.State.State_Type) return String
   is
      Count : constant Natural := Editor.Project.Known_File_Count (S.Project_Runtime.Project);
   begin
      if not Editor.Project.Has_Project (S.Project_Runtime.Project) then
         return Localization.Text ("ui.no_project_open");
      elsif Count = 0 then
         return Localization.Text ("ui.no_project_open_sentence");
      elsif Editor.Project.Has_Last_Refresh_Summary (S.Project_Runtime.Project) then
         declare
            Summary : constant Editor.Project.Project_File_Refresh_Result :=
              Editor.Project.Last_Refresh_Summary (S.Project_Runtime.Project);
            Text : Unbounded_String := To_Unbounded_String
              (Localization.Text
                 ("ui.tpl.project_files_known_files", "count",
                  Localization.Number (Count)));
         begin
            if Summary.Added_Count > 0 or else Summary.Removed_Count > 0 then
               Append (Text, Localization.Text ("ui.last_refresh_fragment"));
               if Summary.Added_Count > 0 then
                  Append (Text, " " & Localization.Text
                                  ("ui.tpl.added_2", "added_count",
                                   Localization.Number (Summary.Added_Count)));
               end if;
               if Summary.Removed_Count > 0 then
                  if Summary.Added_Count > 0 then
                     Append (Text, ",");
                  end if;
                  Append (Text, " " & Localization.Text
                                  ("ui.tpl.removed_3", "removed_count",
                                   Localization.Number (Summary.Removed_Count)));
               end if;
            end if;
            if Summary.Ignored_Path_Count > 0 then
               Append
                 (Text,
                  (if Summary.Added_Count > 0 or else Summary.Removed_Count > 0 then ";"
                   else Localization.Text ("ui.last_refresh_fragment"))
                  & " " & Localization.Text
                    ((if Summary.Ignored_Path_Count = 1 then "ui.tpl.excluded_ignored_path_short"
                      else "ui.tpl.excluded_ignored_paths_short"),
                     "count", Localization.Number (Summary.Ignored_Path_Count)));
            end if;
            if Summary.Invalid_Ignore_Pattern_Count > 0 then
               Append
                 (Text,
                  Localization.Text
                    ((if Summary.Invalid_Ignore_Pattern_Count = 1 then "ui.tpl.last_refresh_ignored_invalid_pattern"
                      else "ui.tpl.last_refresh_ignored_invalid_patterns"),
                     "count", Localization.Number (Summary.Invalid_Ignore_Pattern_Count)));
            end if;
            return To_String (Text);
         end;
      else
         return Localization.Text
                  ("ui.tpl.project_files_known_files", "count",
                   Localization.Number (Count));
      end if;
   end Format_Project_File_Summary_Message;

   function File_Tree_Refresh_Failure_Message
     (Result : Editor.File_Tree.File_Tree_Scan_Result) return String
   is
   begin
      case Result.Status is
         when Editor.File_Tree.File_Tree_Scan_Ok =>
            return Localization.Text ("ui.ok");
         when Editor.File_Tree.File_Tree_No_Project =>
            return Localization.Text ("ui.no_project_open");
         when Editor.File_Tree.File_Tree_Invalid_Root
            | Editor.File_Tree.File_Tree_Root_Not_Found
            | Editor.File_Tree.File_Tree_Root_Not_Directory =>
            return Localization.Text ("ui.project_root_unavailable");
         when Editor.File_Tree.File_Tree_Permission_Denied =>
            return Localization.Text ("ui.permission_denied");
         when Editor.File_Tree.File_Tree_Read_Error =>
            return Localization.Text ("ui.file_tree_unavailable");
      end case;
   end File_Tree_Refresh_Failure_Message;

   procedure Execute_Refresh_Project_Files
     (S : in out Editor.State.State_Type)
   is
      Result : Editor.Project.Project_File_Refresh_Result;
   begin
      Editor.Project.Refresh_Known_Files (S.Project_Runtime.Project, Result);
      if Result.Status = Editor.Project.Project_File_Refresh_Ok then
         Editor.Executor.Semantic_Index_Commands.Rebuild_Language_Index_After_File_Lifecycle (S);
         if Editor.Quick_Open.Is_Open (S.Surface.Quick_Open) then
            Editor.Executor.Recompute_Quick_Open (S);
         end if;
         if Editor.Project_Search.Has_Query (S.Surface.Project_Search) then
            Editor.Executor.Project_Search_Result_Commands.Execute_Rerun_Project_Search (S);
         else
            Editor.Project_Search.Clear_Results_Preserve_Query (S.Surface.Project_Search);
         end if;
         Editor.Executor.Shared_Services.Report_Success
           (S, Format_Project_File_Refresh_Message (Result));
      else
         Editor.Executor.Shared_Services.Report_Error
           (S, Localization.Text
              ("ui.tpl.could_not_refresh_project_files", "reason",
               (if Length (Result.Failure_Reason) > 0 then To_String (Result.Failure_Reason)
                else Localization.Text ("ui.filesystem_error"))));
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Refresh_Project_Files;

   procedure Execute_Project_Files_Summary
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Shared_Services.Report_Info (S, Format_Project_File_Summary_Message (S));
      Editor.Render_Cache.Invalidate_All;
   end Execute_Project_Files_Summary;

   procedure Execute_Reveal_Active_File_In_Tree
     (S : in out Editor.State.State_Type)
   is
      Path       : Unbounded_String := Null_Unbounded_String;
      Found      : Boolean := False;
      Node       : Editor.File_Tree.File_Tree_Node_Id := Editor.File_Tree.No_File_Tree_Node;
      Parent     : Editor.File_Tree.File_Tree_Node_Id := Editor.File_Tree.No_File_Tree_Node;
      Row_Found  : Boolean := False;
      Row        : Natural := 0;
   begin
      Editor.Buffers.Ensure_Global_Registry (S);
      if S.Buffer_Lifecycle.Active_Buffer_Token = Natural (Editor.Buffers.Global_Active_Buffer) then
         Editor.Buffers.Sync_Global_Active_From_State (S);
      elsif Editor.Buffers.Global_Active_Buffer /= Editor.Buffers.No_Buffer then
         Editor.Buffers.Load_Global_Active_Into_State (S);
      end if;

      if Editor.Buffers.Global_Active_Buffer = Editor.Buffers.No_Buffer then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_active_buffer_sentence"));
         return;
      elsif not S.Buffer_Lifecycle.File_Info.Has_Path or else Length (S.Buffer_Lifecycle.File_Info.Path) = 0 then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.active_buffer_has_no_file_path"));
         return;
      elsif not Editor.Project.Has_Project (S.Project_Runtime.Project) then
         Editor.Executor.Shared_Services.Report_Warning (S, Localization.Text ("ui.no_project_open"));
         return;
      end if;

      Path := S.Buffer_Lifecycle.File_Info.Path;
      if not Ada.Directories.Exists (To_String (Path)) then
         Editor.Executor.Shared_Services.Report_Warning (S, Localization.Text ("ui.active_file_no_longer_exists"));
         return;
      elsif not Editor.Project.Is_Under_Project (S.Project_Runtime.Project, To_String (Path)) then
         Editor.Executor.Shared_Services.Report_Info (S,
           Localization.Text ("ui.active_file_is_outside_the_current_project"));
         return;
      elsif Editor.File_Tree.Is_Empty (S.Surface.File_Tree) then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.file_tree_unavailable"));
         return;
      end if;

      declare
         Relative_Path : constant String :=
           Editor.Project.Relative_Path (S.Project_Runtime.Project, To_String (Path));
      begin
         Node := Editor.File_Tree.Find_By_Path (S.Surface.File_Tree, Relative_Path, Found);
      end;
      if not Found or else Node = Editor.File_Tree.No_File_Tree_Node then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.file_tree_refresh_required"));
         return;
      end if;

      Parent := Editor.File_Tree.Node (S.Surface.File_Tree, Node).Parent;
      while Parent /= Editor.File_Tree.No_File_Tree_Node loop
         Editor.File_Tree.Set_Expanded (S.Surface.File_Tree, Parent, True);
         Parent := Editor.File_Tree.Node (S.Surface.File_Tree, Parent).Parent;
      end loop;
      Editor.File_Tree.Rebuild_Visible_Rows (S.Surface.File_Tree);

      Row := Editor.File_Tree_View.Row_For_Node (S.Surface.File_Tree, Node, Row_Found);
      if Row_Found then
         Editor.File_Tree_View.Set_Selected_Row_Index (S.Surface.File_Tree_View, Row);
         Editor.File_Tree_View.Ensure_Selected_Row_Visible
           (S.Surface.File_Tree_View, S.Surface.File_Tree, Editor.File_Tree.Visible_Row_Count (S.Surface.File_Tree));
         Editor.Focus_Management.Set_Focus_Owner
           (S, Editor.Focus_Management.Focus_File_Tree);
         Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.active_file_revealed_in_file_tree"));
      else
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.file_tree_row_unavailable"));
      end if;
   end Execute_Reveal_Active_File_In_Tree;

   procedure Refresh_Project_File_State
     (S : in out Editor.State.State_Type;
      Result : out Editor.File_Tree.File_Tree_Scan_Result;
      Selection_Disappeared : out Boolean;
      Update_Known_Files : Boolean := True)
   is
      Tree   : Editor.File_Tree.File_Tree_State;
      Selected_Found : Boolean := False;
      Selected_Node  : Editor.File_Tree.File_Tree_Node_Id :=
        Editor.File_Tree.No_File_Tree_Node;
      Selected_Path  : Unbounded_String := Null_Unbounded_String;
      Restored_Row   : Natural := 0;
      Default_Collapsed_Load : constant Boolean :=
        Editor.File_Tree.Is_Empty (S.Surface.File_Tree)
        or else Editor.File_Tree.Expanded_Node_Count (S.Surface.File_Tree) <= 1;
   begin
      Selection_Disappeared := False;

      if not Editor.Project.Has_Project (S.Project_Runtime.Project) then
         Editor.File_Tree.Clear (S.Surface.File_Tree);
         Editor.File_Tree_View.Clear_View (S.Surface.File_Tree_View);
         Result.Status := Editor.File_Tree.File_Tree_No_Project;
         return;
      end if;

      Selected_Node := Editor.File_Tree_View.Node_For_Row
        (S.Surface.File_Tree,
         Editor.File_Tree_View.Selected_Row_Index (S.Surface.File_Tree_View),
         Selected_Found);
      if Selected_Found then
         Selected_Path := Editor.File_Tree.Node
           (S.Surface.File_Tree, Selected_Node).Relative_Path;
      end if;

      Tree := Editor.File_Tree.Scan_Project
        (Editor.Project.Root_Path (S.Project_Runtime.Project));
      Result := Editor.File_Tree.Scan_Status (Tree);

      if Result.Status = Editor.File_Tree.File_Tree_Scan_Ok then
         Editor.File_Tree.Preserve_Expanded_Paths_From
           (Tree   => Tree,
            Source => S.Surface.File_Tree);
         if Default_Collapsed_Load
           and then (Length (Selected_Path) = 0
                     or else To_String (Selected_Path) = ".")
         then
            Editor.File_Tree.Expand_File_Ancestors (Tree);
         end if;

         S.Surface.File_Tree := Tree;
         if Update_Known_Files then
            Editor.Executor.Populate_Project_Known_Files_From_File_Tree (S);
         end if;

         if Length (Selected_Path) > 0 then
            declare
               New_Found : Boolean := False;
               New_Node  : constant Editor.File_Tree.File_Tree_Node_Id :=
                 Editor.File_Tree.Find_By_Path
                   (S.Surface.File_Tree, To_String (Selected_Path), New_Found);
               Row_Found : Boolean := False;
            begin
               if New_Found then
                  Restored_Row := Editor.File_Tree_View.Row_For_Node
                    (S.Surface.File_Tree, New_Node, Row_Found);
                  if Row_Found then
                     Editor.File_Tree_View.Set_Selected_Row_Index
                       (S.Surface.File_Tree_View, Restored_Row);
                  else
                     Editor.File_Tree_View.Clear_View (S.Surface.File_Tree_View);
                     Selection_Disappeared := True;
                  end if;
               else
                  Editor.File_Tree_View.Clear_View (S.Surface.File_Tree_View);
                  Selection_Disappeared := True;
               end if;
            end;
         end if;

         Editor.Executor.Validate_File_Tree_View (S);
         if Selection_Disappeared then
            Editor.File_Tree_View.Set_Selected_Row_Index (S.Surface.File_Tree_View, 0);
            Editor.File_Tree_View.Set_Top_Row (S.Surface.File_Tree_View, 1);
         end if;
         Editor.Executor.Project_Search_Result_Commands
           .Refresh_Project_Search_After_File_Lifecycle (S);
         if Editor.Quick_Open.Is_Open (S.Surface.Quick_Open) then
            Editor.Executor.Recompute_Quick_Open (S);
         end if;

         if Ada.Strings.Fixed.Index
           (To_String (Result.Error_Text), "limit reached") /= 0
         then
            Editor.Executor.Shared_Services.Report_Warning (S,
              Localization.Text ("ui.file_tree_refresh_limit_reached"));
         elsif Selection_Disappeared then
            Editor.Executor.Shared_Services.Report_Warning
              (S, Localization.Text ("ui.file_tree_refreshed_selected_path_no_longer_exists"));
         elsif Length (Result.Error_Text) > 0 then
            Editor.Executor.Shared_Services.Report_Warning
              (S, Localization.Text
                    ("ui.tpl.file_tree_refreshed_with_warnings", "error_text",
                     To_String (Result.Error_Text)));
         else
            Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.file_tree_refreshed"));
         end if;
      else
         Editor.File_Tree.Clear (S.Surface.File_Tree);
         Editor.File_Tree_View.Clear_View (S.Surface.File_Tree_View);
         if Update_Known_Files then
            Editor.Project.Clear_Known_Files (S.Project_Runtime.Project);
         end if;
         Editor.Project_Search.Mark_Stale (S.Surface.Project_Search);
         if Editor.Quick_Open.Is_Open (S.Surface.Quick_Open) then
            Editor.Executor.Recompute_Quick_Open (S);
         end if;
      end if;
   end Refresh_Project_File_State;

   procedure Execute_Refresh_File_Tree
     (S : in out Editor.State.State_Type)
   is
      Result : Editor.File_Tree.File_Tree_Scan_Result;
      Selection_Disappeared : Boolean := False;
   begin
      Refresh_Project_File_State (S, Result, Selection_Disappeared);

      if Result.Status = Editor.File_Tree.File_Tree_Scan_Ok then
         if Ada.Strings.Fixed.Index
           (To_String (Result.Error_Text), "limit reached") /= 0
         then
            Editor.Executor.Shared_Services.Report_Warning (S,
              Localization.Text ("ui.file_tree_refresh_limit_reached"));
         elsif Selection_Disappeared then
            Editor.Executor.Shared_Services.Report_Warning
              (S, Localization.Text ("ui.file_tree_refreshed_selected_path_no_longer_exists"));
         elsif Length (Result.Error_Text) > 0 then
            Editor.Executor.Shared_Services.Report_Warning
              (S, Localization.Text
                    ("ui.tpl.file_tree_refreshed_with_warnings", "error_text",
                     To_String (Result.Error_Text)));
         else
            Editor.Executor.Shared_Services.Report_Success (S, Localization.Text ("ui.file_tree_refreshed"));
         end if;
      elsif Result.Status = Editor.File_Tree.File_Tree_No_Project then
         Editor.Executor.Shared_Services.Report_Warning (S, Localization.Text ("ui.no_project_open"));
      else
         Editor.Executor.Shared_Services.Report_Error
           (S, Localization.Text
                 ("ui.tpl.file_tree_refresh_failed", "file_tree_refresh_failure_mess",
                  File_Tree_Refresh_Failure_Message (Result)));
      end if;
   end Execute_Refresh_File_Tree;

end Editor.Executor.Project_File_Index_Commands;
