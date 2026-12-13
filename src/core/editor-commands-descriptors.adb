with Editor.Command_Ids; use Editor.Command_Ids;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Commands.Category_Metadata;
with Editor.Commands.Descriptor_Factory;
with Editor.Commands.Descriptor_Metadata;
with Editor.Commands.Display_Names;
with Editor.Commands.Name_Metadata;
with Editor.Interface_Text;
with Editor.Localization;

package body Editor.Commands.Descriptors is

   function Make_Command_Descriptor
     (Id             : Command_Id;
      Stable_Name    : String;
      Label          : String;
      Description    : String;
      Category       : Command_Category;
      Visible        : Boolean;
      Bindable       : Boolean;
      Destructive    : Boolean := False;
      Lifecycle      : Boolean := False;
      Configuration  : Boolean := False)
      return Command_Descriptor
   is
   begin
      return Descriptor_Factory.Make_Command_Descriptor
        (Id            => Id,
         Stable_Name   => Stable_Name,
         Label         => Label,
         Description   => Description,
         Category      => Category,
         Visible       => Visible,
         Bindable      => Bindable,
         Destructive   => Destructive,
         Lifecycle     => Lifecycle,
         Configuration => Configuration);
   end Make_Command_Descriptor;

   --  A command's name as the user's locale shows it: command.<stable name>
   --  in the catalogue, the code's English otherwise.
   function Shown_Name (Id : Command_Id; English : String) return String is
     (Editor.Interface_Text.Keyed ("command." & Name_Metadata.Stable_Command_Name (Id), English));

   function Descriptor
     (Id : Command_Id) return Command_Descriptor
   is
      Result  : Command_Descriptor := Descriptor_Metadata.Descriptor (Id);
      English : constant String := To_String (Result.Name);
      Summary : constant String := To_String (Result.Description);
      Name    : constant String := Shown_Name (Id, English);
   begin
      if Name = English then
         --  An English locale, or a command the catalogue does not name.
         return Result;
      end if;
      Result.Name := To_Unbounded_String (Name);
      if Summary = "Execute " & English & "." then
         --  The description the descriptor table makes up for a command
         --  without one, made up again in the locale's words.
         Result.Description :=
           To_Unbounded_String (Editor.Localization.Text ("command.default_description", "command", Name));
      else
         Result.Description :=
           To_Unbounded_String
             (Editor.Interface_Text.Keyed
                ("command." & Name_Metadata.Stable_Command_Name (Id) & ".description", Summary));
      end if;
      return Result;
   end Descriptor;

   function Label
     (Id : Command_Id) return String
   is
   begin
      return Shown_Name (Id, Display_Names.Label (Id));
   end Label;

   function Category
     (Id : Command_Id) return Command_Category
   is
   begin
      return Category_Metadata.Category (Id);
   end Category;

   function Category_Label
     (Category : Command_Category) return String
   is
   begin
      return Editor.Interface_Text.Shown (Category_Metadata.Category_Label (Category));
   end Category_Label;

   function Discoverability_Category_Label
     (Id : Command_Id) return String
   is
   begin
      return Editor.Interface_Text.Shown (Category_Metadata.Discoverability_Category_Label (Id));
   end Discoverability_Category_Label;

   function Classification_Label
     (Id : Command_Id) return String
   is
   begin
      return Category_Metadata.Classification_Label (Id);
   end Classification_Label;

   function Surface_Relevance_Label
     (Id : Command_Id) return String
   is
   begin
      return Category_Metadata.Surface_Relevance_Label (Id);
   end Surface_Relevance_Label;

   function Guard_Label
     (Id : Command_Id) return String
   is
   begin
      return Category_Metadata.Guard_Label (Id);
   end Guard_Label;

   function Palette_Commands return Command_Descriptor_Vectors.Vector is
      Result : Command_Descriptor_Vectors.Vector;
      D      : Command_Descriptor;
   begin
      for I in 1 .. Command_Count loop
         D := Descriptor (Command_At (I));
         if D.Visibility = Palette_Command then
            Result.Append (D);
         end if;
      end loop;

      return Result;
   end Palette_Commands;

end Editor.Commands.Descriptors;
