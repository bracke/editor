with Ada.Strings.Unbounded;

with Editor.Focus_Management;
with Editor.Input_Bridge;
with Editor.Layout;
with Editor.Localization;
with Editor.Render_Packet.Geometry;
with Editor.Screen_Reader;
with Editor.State_Buffer;
with Editor.Unicode;
with Editor.View;
with Guikit.Utf8;

package body Editor.Render_Packet.Screen_Reader_Nodes is

   use Ada.Strings.Unbounded;
   use type Editor.Focus_Management.Focus_Owner;

   --  How much of the caret's line the description carries, in characters.
   Max_Line_Characters : constant := 1_000;

   function Window_Node
     (Context : Editor.Render_Packet.Render_Context.Context) return Guikit.Draw.Accessibility_Node
   is
      pragma Unreferenced (Context);
   begin
      return Editor.Screen_Reader.Node
        (Role   => Guikit.Draw.Role_Window,
         X      => 0,
         Y      => 0,
         Width  => Editor.View.Viewport_Width,
         Height => Editor.View.Viewport_Height,
         Name   => Editor.Localization.Text ("window.title"));
   end Window_Node;

   --  The caret's line as UTF-8, at most Max_Line_Characters of it.
   function Caret_Line (Context : Editor.Render_Packet.Render_Context.Context) return String is
      Row    : constant Natural := Context.Snap.Primary_Caret_Logical_Row;
      Result : Unbounded_String;

      procedure Append_Code (Index : Natural; Code : Editor.Unicode.Code_Point) is
         pragma Unreferenced (Index);
      begin
         Append (Result, Guikit.Utf8.Encode (Wide_Wide_Character'Pos (Code)));
      end Append_Code;
   begin
      if not Editor.Render_Packet.Geometry.Has_Row_Start (Context, Row) then
         return "";
      end if;
      declare
         Start : constant Natural := Editor.Render_Packet.Geometry.Index_For_Row_Start (Context, Row);
         Stop  : constant Natural :=
           Natural'Min (Editor.Render_Packet.Geometry.Row_End_Index (Context, Row), Start + Max_Line_Characters);
      begin
         if Stop > Start then
            Editor.Input_Bridge.For_Each_Text_Code_Point_Range (Start, Stop, Append_Code'Access);
         end if;
      end;
      return To_String (Result);
   end Caret_Line;

   function Text_Area_Node
     (Context : Editor.Render_Packet.Render_Context.Context) return Guikit.Draw.Accessibility_Node
   is
      Area : constant Editor.Layout.Rect :=
        Editor.Layout.Editor_Body_Rect (Context.Layout, Editor.View.Viewport_Width, Editor.View.Viewport_Height);
      File      : Editor.State_Buffer.File_State renames Context.State.Buffer_Lifecycle.File_Info;
      Line      : constant String := Editor.Localization.Number (Context.Snap.Primary_Caret_Logical_Row + 1);
      Column    : constant String := Editor.Localization.Number (Context.Snap.Primary_Caret_Col + 1);
      Position  : constant String :=
        (if Context.Snap.Selected_Character_Count > 0
         then Editor.Localization.Text
                ("accessibility.caret_selection",
                 Editor.Localization.Argument_List'
                   [Editor.Localization.Argument_Of ("line", Line),
                    Editor.Localization.Argument_Of ("column", Column),
                    Editor.Localization.Argument_Of
                      ("count", Editor.Localization.Number (Context.Snap.Selected_Character_Count))])
         else Editor.Localization.Text
                ("accessibility.caret",
                 Editor.Localization.Argument_List'
                   [Editor.Localization.Argument_Of ("line", Line),
                    Editor.Localization.Argument_Of ("column", Column)]));
      Text      : constant String := Caret_Line (Context);
   begin
      return Editor.Screen_Reader.Node
        (Role        => Guikit.Draw.Role_Text_Area,
         X           => Area.X,
         Y           => Area.Y,
         Width       => Area.Width,
         Height      => Area.Height,
         Name        =>
           (if File.Has_Path and then Length (File.Display_Name) > 0
            then To_String (File.Display_Name)
            else Editor.Localization.Text ("ui.untitled")),
         Description =>
           (if Text'Length = 0 then Position else Editor.Localization.Label_Value (Position, Text)),
         Focused     =>
           Editor.Focus_Management.Effective_Focus_Owner (Context.State) = Editor.Focus_Management.Focus_Editor);
   end Text_Area_Node;

end Editor.Render_Packet.Screen_Reader_Nodes;
