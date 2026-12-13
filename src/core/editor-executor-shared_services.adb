with Editor.Command_Ids; use Editor.Command_Ids;
with Editor.Executor.Shared_Services;
use Editor.Executor.Shared_Services;
with Ada.Strings;
with Ada.Strings.Fixed;
with Editor.Commands.Workflow_Messages;
with Editor.Messages;
with Editor.State;
with Editor.View;

with Editor.Commands.Reference_Metadata;
with Editor.Localization;


package body Editor.Executor.Shared_Services is

   function Current_Message_Time_Ms return Natural
   is
      Now : constant Duration := Editor.View.Current_Time_Seconds;
   begin
      if Now <= 0.0 then
         return 0;
      elsif Now >= Duration (Natural'Last / 1000) then
         return Natural'Last;
      else
         return Natural (Float (Now) * 1000.0);
      end if;
   end Current_Message_Time_Ms;

   function Default_Message_Config return Editor.Messages.Message_Config
   is
   begin
      return (Default_Lifetime_Ms   => 3_000,
              Error_Lifetime_Ms     => 5_000,
              Max_Visible_Messages  => 3,
              Max_Text_Columns      => 220,
              Replace_Same_Category => True);
   end Default_Message_Config;


   procedure Report_Info
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Info
        (S.Panel.Messages,
         Editor.Commands.Workflow_Messages.Normalize_Workflow_Message (Text),
         Current_Message_Time_Ms, Default_Message_Config);
   end Report_Info;

   procedure Report_Info_Raw
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Info
        (S.Panel.Messages, Text, Current_Message_Time_Ms, Default_Message_Config);
   end Report_Info_Raw;

   function Append_Message_Config return Editor.Messages.Message_Config
   is
      Config : Editor.Messages.Message_Config := Default_Message_Config;
   begin
      Config.Max_Visible_Messages := Natural'Last / 2;
      Config.Replace_Same_Category := False;
      return Config;
   end Append_Message_Config;

   procedure Report_Info_Append
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Info
        (S.Panel.Messages,
         Editor.Commands.Workflow_Messages.Normalize_Workflow_Message (Text),
         Current_Message_Time_Ms, Append_Message_Config);
   end Report_Info_Append;

   procedure Report_Success_Append
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Success
        (S.Panel.Messages, Text, Current_Message_Time_Ms, Append_Message_Config);
   end Report_Success_Append;

   function Visible_Restore_Message_In_History
     (S : Editor.State.State_Type) return Boolean
   is
      Now    : constant Natural := Current_Message_Time_Ms;
      Config : constant Editor.Messages.Message_Config := Default_Message_Config;
      Count  : constant Natural :=
        Editor.Messages.Visible_Count (S.Panel.Messages, Now, Config);
   begin
      for I in 1 .. Count loop
         declare
            --  The message's English, whatever language it is shown in (its
            --  restore details are values in the interface language).
            Text : constant String :=
              Localization.English_Of
                (Editor.Messages.Text
                   (Editor.Messages.Visible_Message (S.Panel.Messages, I, Now, Config)));
         begin
            if Text = "Workspace restored."
              or else Ada.Strings.Fixed.Index
                (Text, "Workspace restored. ") = Text'First
              or else Text = "Workspace restored with missing entries skipped."
              or else Ada.Strings.Fixed.Index
                (Text, "Workspace restored with missing entries skipped. ") =
                  Text'First
            then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Visible_Restore_Message_In_History;

   procedure Report_Warning_Raw
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Warning
        (S.Panel.Messages, Text, Current_Message_Time_Ms, Default_Message_Config);
   end Report_Warning_Raw;


   function Command_Requires_Explicit_Target
     (Id : Editor.Command_Ids.Command_Id) return Boolean
   is
   begin
      return Editor.Commands.Reference_Metadata.Command_Requires_Explicit_Target (Id);
   end Command_Requires_Explicit_Target;

   procedure Report_Success
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Success
        (S.Panel.Messages, Text, Current_Message_Time_Ms, Default_Message_Config);
   end Report_Success;

   procedure Report_Warning
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Warning
        (S.Panel.Messages,
         Editor.Commands.Workflow_Messages.Normalize_Workflow_Message (Text),
         Current_Message_Time_Ms, Default_Message_Config);
   end Report_Warning;


   procedure Report_Error
     (S    : in out Editor.State.State_Type;
      Text : String)
   is
   begin
      Editor.Messages.Push_Error
        (S.Panel.Messages,
         Editor.Commands.Workflow_Messages.Normalize_Workflow_Message (Text),
         Current_Message_Time_Ms, Default_Message_Config);
   end Report_Error;


end Editor.Executor.Shared_Services;
