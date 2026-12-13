with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Availability_Metadata;
with Editor.Commands.Palette_Model; use Editor.Commands.Palette_Model;
with Editor.Commands.Descriptors; use Editor.Commands.Descriptors;
with Ada.Characters.Handling;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Build_UI;
with Editor.Build_UI_Actions;
with Editor.Command_Palette;
with Editor.Commands.Name_Metadata;
with Editor.Executor.Availability;
with Editor.Feature_Diagnostics;
with Editor.Keybindings;
with Editor.Overlay_Focus;
with Editor.Problems;
with Editor.State;
with Guikit.Command_Palette;
with Editor.Localization;



package body Editor.Executor.Command_Palette_Projection is

   function Lower (Text : String) return String
   is
   begin
      return Ada.Characters.Handling.To_Lower (Text);
   end Lower;

   procedure Command_Palette_Candidates
     (S      : Editor.State.State_Type;
      Result : out Editor.Commands.Palette_Model.Command_Palette_Candidate_Vectors.Vector)
   is
      All_Commands : constant Editor.Commands.Descriptors.Command_Descriptor_Vectors.Vector :=
        Editor.Commands.Descriptors.Palette_Commands;
      Query : constant String :=
        To_String (Editor.Command_Palette.Current.Query);
      Score : Natural := 0;

      function Starts_With (Text : String; Prefix : String) return Boolean is
      begin
         return Text'Length >= Prefix'Length
           and then Text (Text'First .. Text'First + Prefix'Length - 1) = Prefix;
      end Starts_With;

      function Relevance_Boost (Id : Editor.Command_Ids.Command_Id) return Natural is
         Stable : constant String := Editor.Commands.Name_Metadata.Stable_Command_Name (Id);
         Previous : constant Editor.Overlay_Focus.Previous_Focus_Target :=
           Editor.Overlay_Focus.Previous_Focus (S.Panel.Overlay_Focus);
      begin
         --  while the Command Palette owns overlay focus, rank
         --  commands for the surface that opened it. This is pure projection
         --  metadata: it never changes focus, injects row payloads, or hides
         --  unrelated commands.
         case Previous is
            when Editor.Overlay_Focus.Previous_File_Tree =>
               if Starts_With (Stable, "file-tree.") then
                  return 50;
               end if;
            when Editor.Overlay_Focus.Previous_Search_Results =>
               if Starts_With (Stable, "project-search.")
                 or else Starts_With (Stable, "search-results.")
               then
                  return 50;
               end if;
            when Editor.Overlay_Focus.Previous_Problems =>
               if Starts_With (Stable, "diagnostics.")
                 or else Starts_With (Stable, "problems.")
               then
                  return 50;
               end if;
            when Editor.Overlay_Focus.Previous_Editor_Text
               | Editor.Overlay_Focus.Previous_None =>
               null;
         end case;
         return 0;
      end Relevance_Boost;

      function State_Context_For
        (Id : Editor.Command_Ids.Command_Id) return String
      is
         Stable : constant String := Editor.Commands.Name_Metadata.Stable_Command_Name (Id);
      begin
         if Starts_With (Stable, "problems.") then
            return
              Localization.Text
                ("ui.command_palette_projection.problems_state",
                 Arguments =>
                   [Localization.Argument_Of
                      ("filter", Editor.Problems.Severity_Filter_Label (S.Panel.Problems_View.Severity_Filter)),
                    Localization.Argument_Of
                      ("sort", Editor.Problems.Sort_Mode_Label (S.Panel.Problems_View.Sort_Mode)),
                    Localization.Argument_Of
                      ("group", Editor.Problems.Group_Mode_Label (S.Panel.Problems_View.Group_Mode))]);
         elsif Starts_With (Stable, "diagnostics.") then
            return
              Localization.Text
                ("ui.command_palette_projection.diagnostics_state",
                 Arguments =>
                   [Localization.Argument_Of
                      ("suppressed",
                       Localization.Number
                         (Editor.Feature_Diagnostics.Suppressed_Diagnostic_Count (S.Panel.Feature_Diagnostics))),
                    Localization.Argument_Of
                      ("visible",
                       Localization.Number
                         (Editor.Feature_Diagnostics.Visible_Row_Count (S.Panel.Feature_Diagnostics)))]);
         elsif Starts_With (Stable, "build.") then
            declare
               Snapshot : constant Editor.Build_UI.Build_UI_Render_Snapshot :=
                 Editor.Build_UI_Actions.Build_UI_Operability_Snapshot (S);
               Selected : constant Natural :=
                 Editor.Build_UI.Selected_Action_Row
                   (S.Build.Build_UI, Natural (Snapshot.Actions.Length));
               Selected_Label : constant String :=
                 (if Selected = 0 then Localization.Text ("ui.none_2")
                  else To_String (Snapshot.Actions.Element (Selected - 1).Label));
            begin
               return
                 Localization.Text
                   ((if Snapshot.Visible then "ui.command_palette_projection.build_state_visible"
                     else "ui.command_palette_projection.build_state_hidden"),
                    Arguments =>
                      [Localization.Argument_Of ("action", Selected_Label),
                       Localization.Argument_Of ("request_status", To_String (Snapshot.Request_Status_Label)),
                       Localization.Argument_Of ("run_status", To_String (Snapshot.Run_Command_Status_Label))]);
            end;
         else
            return "";
         end if;
      end State_Context_For;

   begin
      Result.Clear;
      Editor.Command_Palette.Clear_Command_State_Contexts;

      for D of All_Commands loop
         declare
            Binding : constant Editor.Keybindings.Command_Keybinding_Info :=
              Editor.Keybindings.Primary_Binding_For_Command (D.Id);
         begin
            Score := Editor.Command_Palette.Metadata_Match_Score
              (Label          => To_String (D.Name),
               Stable_Name    => Editor.Commands.Name_Metadata.Stable_Command_Name (D.Id),
               Category_Label => Editor.Commands.Descriptors.Discoverability_Category_Label
                 (D.Id),
               Description    => To_String (D.Description),
               Keybinding     =>
                 (if Editor.Command_Palette.Current_Config.Show_Keybindings
                  then To_String (Binding.Display)
                  else ""),
               Query          => Query);
            if Score > 0 then
               Score := Score + Relevance_Boost (D.Id);
            end if;
         end;

         if Score > 0 then
            declare
               A : constant Editor.Commands.Availability_Metadata.Command_Availability :=
                 Editor.Executor.Availability.Command_Availability (S, D.Id);
            begin
               declare
                  Binding : constant Editor.Keybindings.Command_Keybinding_Info :=
                    Editor.Keybindings.Primary_Binding_For_Command (D.Id);
               begin
                  declare
                     Candidate : constant Editor.Commands.Palette_Model.Command_Palette_Candidate :=
                        (Id                 => D.Id,
                        Label              => D.Name,
                        Description        => D.Description,
                        Category           => D.Category,
                        Category_Label     => To_Unbounded_String
                          (Editor.Commands.Descriptors.Discoverability_Category_Label (D.Id)),
                        Available          => Editor.Commands.Availability_Metadata.Is_Available (A),
                        Reason             => A.Reason,
                        Has_Keybinding     => D.Bindable and then Binding.Has_Binding,
                        Keybinding_Display => Binding.Display,
                        Reference_Summary  => D.Summary,
                        Family             => D.Family,
                        Effect_Classification => D.Effect_Classification,
                        Match_Score        => Score,
                        Registry_Order     => Editor.Command_Palette.Descriptor_Registry_Order (D.Id));
                  begin
                     if Editor.Command_Palette.Candidate_Passes_Transient_Filters
                          (Candidate)
                     then
                        Editor.Command_Palette.Set_Command_State_Context
                          (D.Id, State_Context_For (D.Id));
                        Result.Append (Candidate);
                     end if;
                  end;
               end;
            end;
         end if;
      end loop;

      Editor.Command_Palette.Sort_Candidates (Result);
   end Command_Palette_Candidates;

   procedure Project_Guikit_Commands
     (S      : Editor.State.State_Type;
      Result : out Guikit.Command_Palette.Command_Vectors.Vector)
   is
      Candidates : Editor.Commands.Palette_Model.Command_Palette_Candidate_Vectors.Vector;
   begin
      Result.Clear;
      Command_Palette_Candidates (S, Candidates);
      for C of Candidates loop
         Result.Append
           (Guikit.Command_Palette.Command'
              (Id          => Editor.Command_Ids.Command_Id'Pos (C.Id),
               Identifier  =>
                 To_Unbounded_String (Editor.Commands.Name_Metadata.Stable_Command_Name (C.Id)),
               Label       => C.Label,
               Description => C.Description,
               Shortcut    => C.Keybinding_Display,
               Enabled     => C.Available,
               Icon        => Guikit.Command_Palette.No_Icon));
      end loop;
   end Project_Guikit_Commands;


end Editor.Executor.Command_Palette_Projection;
