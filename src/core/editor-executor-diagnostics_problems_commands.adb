with Editor.Diagnostics;
with Editor.Executor;
with Editor.Executor.Diagnostics_Navigation_Commands;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Editor.Executor.Diagnostics_Commands;
with Editor.Executor.Panel_Focus_Commands;
with Editor.Focus_Management;
with Editor.Panels;
with Editor.Problems;
with Editor.Render_Cache;
with Editor.State;
with Editor.Localization;

package body Editor.Executor.Diagnostics_Problems_Commands is

   use type Editor.Diagnostics.Diagnostic_Index;

   procedure Execute_Problems_Move_Up
     (S : in out Editor.State.State_Type)
   is
      Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Filtered_Snapshot
          (Editor.Problems.Build_Snapshot (S.Panel.Diagnostics), S.Panel.Problems_View);
   begin
      if Editor.Problems.Row_Count (Snapshot) = 0 then
         Editor.Problems.Ensure_Valid_Selection (S.Panel.Problems_View, Snapshot);
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_problems"));
      else
         Editor.Problems.Move_Selection
           (S.Panel.Problems_View, Snapshot, Editor.Problems.Previous_Row, True);
         Editor.Problems.Ensure_Selected_Row_Visible
           (S.Panel.Problems_View, Snapshot, Editor.Executor.Problems_Visible_Row_Count);
         Editor.Focus_Management.Set_Focus_Owner
           (S, Editor.Focus_Management.Focus_Diagnostics);
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Move_Up;

   procedure Execute_Problems_Move_Down
     (S : in out Editor.State.State_Type)
   is
      Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Filtered_Snapshot
          (Editor.Problems.Build_Snapshot (S.Panel.Diagnostics), S.Panel.Problems_View);
   begin
      if Editor.Problems.Row_Count (Snapshot) = 0 then
         Editor.Problems.Ensure_Valid_Selection (S.Panel.Problems_View, Snapshot);
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_problems"));
      else
         Editor.Problems.Move_Selection
           (S.Panel.Problems_View, Snapshot, Editor.Problems.Next_Row, True);
         Editor.Problems.Ensure_Selected_Row_Visible
           (S.Panel.Problems_View, Snapshot, Editor.Executor.Problems_Visible_Row_Count);
         Editor.Focus_Management.Set_Focus_Owner
           (S, Editor.Focus_Management.Focus_Diagnostics);
      end if;
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Move_Down;

   procedure Execute_Problems_Page_Up
     (S : in out Editor.State.State_Type)
   is
      Steps : constant Natural := Editor.Executor.Problems_Visible_Row_Count;
   begin
      for I in 1 .. Steps loop
         Execute_Problems_Move_Up (S);
      end loop;
   end Execute_Problems_Page_Up;

   procedure Execute_Problems_Page_Down
     (S : in out Editor.State.State_Type)
   is
      Steps : constant Natural := Editor.Executor.Problems_Visible_Row_Count;
   begin
      for I in 1 .. Steps loop
         Execute_Problems_Move_Down (S);
      end loop;
   end Execute_Problems_Page_Down;

   procedure Execute_Problems_Open_Selected
     (S : in out Editor.State.State_Type)
   is
      Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Filtered_Snapshot
          (Editor.Problems.Build_Snapshot (S.Panel.Diagnostics), S.Panel.Problems_View);
      Found : Boolean := False;
      Diagnostic_Index : constant Editor.Diagnostics.Diagnostic_Index :=
        Editor.Problems.Diagnostic_For_Row
          (Snapshot, Editor.Problems.Selected_Row_Index (S.Panel.Problems_View), Found);
      Problem_Row : Editor.Problems.Problem_Row;
   begin
      if not Found or else Diagnostic_Index = Editor.Diagnostics.No_Diagnostic then
         Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.no_diagnostic_selected"));
         Editor.Render_Cache.Invalidate_All;
         return;
      end if;

      Problem_Row := Editor.Problems.Row
        (Snapshot, Positive (Editor.Problems.Selected_Row_Index (S.Panel.Problems_View)));
      if not Editor.Problems.Row_Has_Target (Problem_Row) then
         Editor.Executor.Shared_Services.Report_Info
           (S, Editor.Problems.Row_Target_Unavailable_Label (Problem_Row));
         Editor.Render_Cache.Invalidate_All;
         return;
      end if;

      Editor.Executor.Diagnostics_Navigation_Commands.Execute_Jump_To_Diagnostic
        (S, Diagnostic_Index);
      Editor.Focus_Management.Restore_Focus_To_Editor (S);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Open_Selected;

   procedure Execute_Problems_Filter
     (S      : in out Editor.State.State_Type;
      Filter : Editor.Problems.Problems_Severity_Filter)
   is
      Full_Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Build_Snapshot (S.Panel.Diagnostics);
      Visible : Editor.Problems.Problems_Snapshot;
   begin
      Editor.Problems.Set_Severity_Filter (S.Panel.Problems_View, Filter);
      Visible := Editor.Problems.Filtered_Snapshot
        (Full_Snapshot, S.Panel.Problems_View);
      Editor.Problems.Ensure_Valid_Selection (S.Panel.Problems_View, Visible);
      Editor.Problems.Ensure_Selected_Row_Visible
        (S.Panel.Problems_View, Visible, Editor.Executor.Problems_Visible_Row_Count);
      Editor.Panels.Set_Bottom_Content
        (S.Panel.Panels, Editor.Panels.Problems_Content);
      Editor.Panels.Set_Visible
        (S.Panel.Panels, Editor.Panels.Bottom_Panel, True);
      Editor.Focus_Management.Set_Focus_Owner
        (S, Editor.Focus_Management.Focus_Diagnostics);
      Editor.Executor.Shared_Services.Report_Info
        (S, Localization.Text
              ("ui.tpl.problems_filter_2", "severity_filter_label",
               Editor.Problems.Severity_Filter_Label (Filter)));
      Editor.Panels.Set_Current (S.Panel.Panels);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Filter;

   procedure Execute_Problems_Sort
     (S    : in out Editor.State.State_Type;
      Sort : Editor.Problems.Problems_Sort_Mode)
   is
      Full_Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Build_Snapshot (S.Panel.Diagnostics);
      Visible : Editor.Problems.Problems_Snapshot;
   begin
      S.Panel.Problems_View.Sort_Mode := Sort;
      Visible := Editor.Problems.Review_Snapshot
        (Full_Snapshot, S.Panel.Problems_View);
      Editor.Problems.Ensure_Valid_Selection (S.Panel.Problems_View, Visible);
      Editor.Problems.Ensure_Selected_Row_Visible
        (S.Panel.Problems_View, Visible, Editor.Executor.Problems_Visible_Row_Count);
      Editor.Panels.Set_Bottom_Content
        (S.Panel.Panels, Editor.Panels.Problems_Content);
      Editor.Panels.Set_Visible
        (S.Panel.Panels, Editor.Panels.Bottom_Panel, True);
      Editor.Focus_Management.Set_Focus_Owner
        (S, Editor.Focus_Management.Focus_Diagnostics);
      case Sort is
         when Editor.Problems.Problems_Sort_By_Location =>
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.problems_sort_location"));
         when Editor.Problems.Problems_Sort_By_Severity =>
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.problems_sort_severity"));
         when Editor.Problems.Problems_Sort_By_Source =>
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.problems_sort_source"));
      end case;
      Editor.Panels.Set_Current (S.Panel.Panels);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Sort;

   procedure Execute_Problems_Group
     (S     : in out Editor.State.State_Type;
      Group : Editor.Problems.Problems_Group_Mode)
   is
      Full_Snapshot : constant Editor.Problems.Problems_Snapshot :=
        Editor.Problems.Build_Snapshot (S.Panel.Diagnostics);
      Visible : Editor.Problems.Problems_Snapshot;
   begin
      S.Panel.Problems_View.Group_Mode := Group;
      Visible := Editor.Problems.Review_Snapshot
        (Full_Snapshot, S.Panel.Problems_View);
      Editor.Problems.Ensure_Valid_Selection (S.Panel.Problems_View, Visible);
      Editor.Problems.Ensure_Selected_Row_Visible
        (S.Panel.Problems_View, Visible, Editor.Executor.Problems_Visible_Row_Count);
      Editor.Panels.Set_Bottom_Content
        (S.Panel.Panels, Editor.Panels.Problems_Content);
      Editor.Panels.Set_Visible
        (S.Panel.Panels, Editor.Panels.Bottom_Panel, True);
      Editor.Focus_Management.Set_Focus_Owner
        (S, Editor.Focus_Management.Focus_Diagnostics);
      case Group is
         when Editor.Problems.Problems_Group_By_Severity =>
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.problems_group_severity"));
         when Editor.Problems.Problems_Group_By_Source =>
            Editor.Executor.Shared_Services.Report_Info (S, Localization.Text ("ui.problems_group_source"));
      end case;
      Editor.Panels.Set_Current (S.Panel.Panels);
      Editor.Render_Cache.Invalidate_All;
   end Execute_Problems_Group;

   procedure Execute_Problems_Focus_Editor
     (S : in out Editor.State.State_Type)
   is
   begin
      Editor.Executor.Panel_Focus_Commands.Execute_Focus_Editor_Text (S);
   end Execute_Problems_Focus_Editor;

end Editor.Executor.Diagnostics_Problems_Commands;
