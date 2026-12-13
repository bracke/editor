with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Commands.Availability_Metadata;
with Editor.Project;
with Editor.Recent_Projects;
with Editor.Localization;

package body Editor.Executor.Project_Lifecycle_Availability_Commands is

   function Project_Lifecycle_Command_Availability
     (S  : Editor.State.State_Type;
      Id : Editor.Command_Ids.Command_Id)
      return Editor.Commands.Availability_Metadata.Command_Availability
   is
      function Has_Project return Boolean is
      begin
         return Editor.Project.Has_Project (S.Project_Runtime.Project);
      end Has_Project;
   begin
      case Id is
         when Editor.Command_Ids.Command_Open_Project =>
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Switch_Project =>
            return Editor.Commands.Availability_Metadata.Unavailable (
              Localization.Text ("ui.no_target_project_selected"));

         when Editor.Command_Ids.Command_Close_Project
            | Editor.Command_Ids.Command_Clear_Project =>
            if not Has_Project then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_project_open"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Show_Recent_Projects =>
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Clear_Recent_Projects =>
            if Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_recent_projects"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Open_Selected_Recent_Project =>
            if Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_recent_project_selected"));
            else
               declare
                  Total : constant Natural :=
                    Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects);
                  Selected : constant Positive :=
                    (if S.Project_Runtime.Recent_Project_Selected_Index in 1 .. Total
                     then Positive (S.Project_Runtime.Recent_Project_Selected_Index)
                     else 1);
                  Item : constant Editor.Recent_Projects.Recent_Project_Entry :=
                    Editor.Recent_Projects.Item (S.Project_Runtime.Recent_Projects, Selected);
               begin
                  if not Editor.Recent_Projects.Is_Available (Item) then
                     return Editor.Commands.Availability_Metadata.Unavailable
                       (Localization.Text ("ui.selected_recent_project_is_unavailable"));
                  end if;
               end;
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Remove_Selected_Recent_Project =>
            if Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (
                 Localization.Text ("ui.no_recent_project_selected"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when Editor.Command_Ids.Command_Remove_Missing_Recent_Projects =>
            if Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_recent_projects"));
            end if;
            for Index in 1 .. Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) loop
               if not Editor.Recent_Projects.Is_Available
                 (Editor.Recent_Projects.Item (S.Project_Runtime.Recent_Projects, Index))
               then
                  return Editor.Commands.Availability_Metadata.Available;
               end if;
            end loop;
            return Editor.Commands.Availability_Metadata.Unavailable (
              Localization.Text ("ui.no_unavailable_recent_projects"));

         when Editor.Command_Ids.Command_Select_Next_Recent_Project
            | Editor.Command_Ids.Command_Select_Previous_Recent_Project =>
            if Editor.Recent_Projects.Count (S.Project_Runtime.Recent_Projects) = 0 then
               return Editor.Commands.Availability_Metadata.Unavailable (Localization.Text ("ui.no_recent_projects"));
            end if;
            return Editor.Commands.Availability_Metadata.Available;

         when others =>
            return Editor.Commands.Availability_Metadata.Unavailable
              (Localization.Text ("ui.command_is_not_a_project_lifecycle_command"));
      end case;
   end Project_Lifecycle_Command_Availability;

end Editor.Executor.Project_Lifecycle_Availability_Commands;
