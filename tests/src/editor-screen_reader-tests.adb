with AUnit.Assertions; use AUnit.Assertions;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Editor.Command_Palette;
with Editor.Input_Bridge;
with Editor.Localization;
with Editor.Render_Packet;
with Editor.Scrollbars;
with Editor.State;
with Editor.View;
with Guikit.Accessibility;
with Guikit.Draw;

package body Editor.Screen_Reader.Tests is

   use type Guikit.Draw.Accessibility_Role;

   overriding function Name
     (T : Screen_Reader_Test_Case) return AUnit.Message_String
   is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Editor.Screen_Reader");
   end Name;

   function Node_At
     (Role     : Guikit.Draw.Accessibility_Role;
      X, Y     : Natural;
      Width    : Natural;
      Height   : Natural;
      Name     : String := "";
      Selected : Boolean := False) return Guikit.Draw.Accessibility_Node is
     (Editor.Screen_Reader.Node (Role, X, Y, Width, Height, Name, Selected => Selected));

   --  The first node of Role (named Name, when given) in Nodes; 0 for none.
   function Find
     (Nodes : Node_Vector;
      Role  : Guikit.Draw.Accessibility_Role;
      Name  : String := "") return Natural is
   begin
      for Index in Nodes.First_Index .. Nodes.Last_Index loop
         if Nodes (Index).Role = Role and then (Name = "" or else To_String (Nodes (Index).Name) = Name) then
            return Index;
         end if;
      end loop;
      return 0;
   end Find;

   --  Node's parent in the tree the screen reader is given.
   function Parent_Of (Nodes : Node_Vector; Node : Positive) return Natural is
     (Guikit.Accessibility.Tree_Of (Nodes).Nodes (Node).Parent);

   function Contains (Text : Unbounded_String; Part : String) return Boolean is
     (Ada.Strings.Fixed.Index (To_String (Text), Part) > 0);

   --  A three-line Ada document, main.adb, in an 800 by 600 window.
   procedure Prepare_Document is
      S : Editor.State.State_Type;
   begin
      Editor.State.Init (S);
      Editor.State.Load_Text (S, "alpha" & ASCII.LF & "beta" & ASCII.LF & "gamma");
      S.Buffer_Lifecycle.File_Info.Has_Path := True;
      S.Buffer_Lifecycle.File_Info.Path := To_Unbounded_String ("main.adb");
      S.Buffer_Lifecycle.File_Info.Display_Name := To_Unbounded_String ("main.adb");
      Editor.Input_Bridge.Set_State_For_Test (S);
      Editor.View.Set_Viewport (800, 600);
      Editor.Scrollbars.Reset;
      Editor.Command_Palette.Reset;
   end Prepare_Document;

   function Built_Frame return Node_Vector is
      Packet : Editor.Render_Packet.Render_Packet;
   begin
      Editor.Input_Bridge.Build_Render_Packet (Packet);
      return Editor.Screen_Reader.Frame_Nodes;
   end Built_Frame;

   procedure Test_Editor_Frame
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Prepare_Document;
      declare
         Nodes     : constant Node_Vector := Built_Frame;
         Text_Area : constant Natural := Find (Nodes, Guikit.Draw.Role_Text_Area);
         Status    : constant Natural := Find (Nodes, Guikit.Draw.Role_Status);
         Position  : constant String :=
           Editor.Localization.Text
             ("accessibility.caret",
              Editor.Localization.Argument_List'
                [Editor.Localization.Argument_Of ("line", "1"),
                 Editor.Localization.Argument_Of ("column", "1")]);
      begin
         Assert (not Nodes.Is_Empty and then Nodes (1).Role = Guikit.Draw.Role_Window,
                 "the window is the frame's first node");
         Assert (To_String (Nodes (1).Name) = Editor.Localization.Text ("window.title"),
                 "the window is named by its title");
         Assert (Nodes (1).Width = 800 and then Nodes (1).Height = 600, "the window covers the viewport");
         Assert (Text_Area > 0, "the frame has a text area");
         Assert (To_String (Nodes (Text_Area).Name) = "main.adb", "the text area is named by its document");
         Assert (Contains (Nodes (Text_Area).Description, Position),
                 "the text area describes the caret's line and column");
         Assert (Contains (Nodes (Text_Area).Description, "alpha"),
                 "the text area describes the caret's line text");
         Assert (Nodes (Text_Area).Focused, "the text area holds the editor's keyboard focus");
         Assert (Parent_Of (Nodes, Text_Area) = 1, "the text area nests in the window");
         Assert (Find (Nodes, Guikit.Draw.Role_Tab_List, Editor.Localization.Text ("ui.open_buffers"))
                   in 2 .. Text_Area - 1,
                 "the open documents' tab list comes before the text");
         Assert ((for some Node of Nodes =>
                    Node.Role = Guikit.Draw.Role_Tab and then Node.Selected
                    and then To_String (Node.Name) = "main.adb"),
                 "the active document's tab is selected and named by it");
         Assert (Status > Text_Area, "the status bar follows the text in reading order");
         Assert (Length (Nodes (Status).Name) > 0, "the status bar is named by its text");
         Assert (Parent_Of (Nodes, Status) = 1, "the status bar nests in the window");
         Assert (Find (Nodes, Guikit.Draw.Role_Window) = 1
                   and then (for all Index in 2 .. Nodes.Last_Index => Nodes (Index).Role /= Guikit.Draw.Role_Window),
                 "the frame has one window");
      end;
   end Test_Editor_Frame;

   procedure Test_Command_Palette_Frame
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Prepare_Document;
      Editor.Command_Palette.Open;
      declare
         Nodes  : constant Node_Vector := Built_Frame;
         Name   : constant String := Editor.Localization.Text ("ui.command_palette");
         Dialog : constant Natural := Find (Nodes, Guikit.Draw.Role_Dialog, Name);
         List   : constant Natural := Find (Nodes, Guikit.Draw.Role_List, Name);
         Field  : constant Natural := Find (Nodes, Guikit.Draw.Role_Text_Input);
         Items  : Natural := 0;
         Chosen : Natural := 0;
         Other  : Natural := 0;
      begin
         Assert (Dialog > 0, "the palette is a dialog named by the catalogue");
         Assert (List > Dialog, "its results are a list named by the catalogue");
         Assert (Field > Dialog and then Parent_Of (Nodes, Field) = Dialog, "its query field nests in it");
         Assert (Parent_Of (Nodes, Dialog) /= Find (Nodes, Guikit.Draw.Role_Text_Area),
                 "the palette drawn over the text does not nest in the text area");
         for Index in List + 1 .. Nodes.Last_Index loop
            if Nodes (Index).Role = Guikit.Draw.Role_List_Item then
               Items := Items + 1;
               Assert (Parent_Of (Nodes, Index) = List, "each result nests in the results list");
               Assert (Length (Nodes (Index).Name) > 0, "each result is named by its command");
               if Nodes (Index).Selected and then Chosen = 0 then
                  Chosen := Index;
               elsif Other = 0 then
                  Other := Index;
               end if;
            end if;
         end loop;
         Assert (Items > 1, "the palette lists its commands");
         Assert (Find (Nodes, Guikit.Draw.Role_Button, Editor.Localization.Text ("ui.close")) > Dialog,
                 "the close button is named by the catalogue");
         Assert (Chosen > 0 and then Other > 0, "the palette marks one result selected");
         declare
            Moved : constant Action := Action_For (Nodes, Other, Select_Request);
            Run   : constant Action := Action_For (Nodes, Other, Activate_Request);
         begin
            Assert (Moved.Kind = Move_Selection and then Moved.Steps /= 0 and then not Moved.Then_Enter,
                    "selecting a result moves the palette's selection to it");
            Assert (Run.Kind = Move_Selection and then Run.Steps = Moved.Steps and then Run.Then_Enter,
                    "activating a result moves to it and presses Enter");
            Assert (Action_For (Nodes, Chosen, Select_Request).Kind = No_Action,
                    "selecting the selected result does nothing");
         end;
      end;
      Editor.Command_Palette.Reset;
   end Test_Command_Palette_Frame;

   procedure Test_Request_Routing
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Nodes : Node_Vector;
   begin
      Nodes.Append (Node_At (Guikit.Draw.Role_Window, 0, 0, 800, 600, "editor"));
      Nodes.Append (Node_At (Guikit.Draw.Role_Tab_List, 0, 0, 800, 20, "tabs"));
      Nodes.Append (Node_At (Guikit.Draw.Role_Tab, 0, 0, 100, 20, "a.adb", Selected => True));
      Nodes.Append (Node_At (Guikit.Draw.Role_Tab, 100, 0, 100, 20, "b.adb"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List, 0, 20, 200, 100, "files"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 0, 20, 200, 20, "src", Selected => True));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 0, 40, 200, 20, "main.adb"));
      Nodes.Append (Node_At (Guikit.Draw.Role_Text_Area, 200, 20, 600, 560, "a.adb"));
      Nodes.Append (Node_At (Guikit.Draw.Role_Dialog, 300, 100, 400, 200, "palette"));
      Nodes.Append (Node_At (Guikit.Draw.Role_Button, 680, 100, 20, 20, "close"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List, 300, 140, 400, 100, "commands"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 300, 140, 400, 20, "one"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 300, 160, 400, 20, "two", Selected => True));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 300, 180, 400, 20, "three"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 300, 200, 400, 20, "four"));
      declare
         Tab   : constant Action := Action_For (Nodes, 4, Focus_Request);
         Row   : constant Action := Action_For (Nodes, 7, Activate_Request);
         Down  : constant Action := Action_For (Nodes, 15, Select_Request);
         Up    : constant Action := Action_For (Nodes, 12, Activate_Request);
         Again : constant Action := Action_For (Nodes, 13, Activate_Request);
         Close : constant Action := Action_For (Nodes, 10, Activate_Request);
      begin
         Assert (Tab.Kind = Click and then Tab.X = 150 and then Tab.Y = 10, "a tab is clicked at its centre");
         Assert (Row.Kind = Click and then Row.X = 100 and then Row.Y = 50 and then not Row.Then_Enter,
                 "a file tree row is clicked at its centre, as a click opens it");
         Assert (Down.Kind = Move_Selection and then Down.Steps = 2 and then not Down.Then_Enter,
                 "a dialog's row below the selection is reached with Down");
         Assert (Up.Kind = Move_Selection and then Up.Steps = -1 and then Up.Then_Enter,
                 "activating a row above the selection goes Up, then presses Enter");
         Assert (Again.Kind = Move_Selection and then Again.Steps = 0 and then Again.Then_Enter,
                 "activating the selected row presses Enter");
         Assert (Close.Kind = Click and then Close.X = 690 and then Close.Y = 110,
                 "activating a button clicks it");
      end;
      Assert (Action_For (Nodes, 10, Focus_Request).Kind = No_Action, "focusing a button does not press it");
      Assert (Action_For (Nodes, 8, Focus_Request).Kind = No_Action, "the text area takes no request");
      Assert (Action_For (Nodes, 1, Activate_Request).Kind = No_Action, "the window takes no request");
      Assert (Action_For (Nodes, 0, Activate_Request).Kind = No_Action
                and then Action_For (Nodes, 99, Activate_Request).Kind = No_Action,
              "a node out of range takes no request");
   end Test_Request_Routing;

   procedure Test_Gathering_And_Helpers
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Nodes : Node_Vector;
   begin
      Begin_Frame;
      Add (Node_At (Guikit.Draw.Role_Window, 0, 0, 10, 10, "w"));
      End_Frame;
      Add (Node_At (Guikit.Draw.Role_Button, 0, 0, 1, 1, "late"));
      Assert (Natural (Frame_Nodes.Length) = 1, "only nodes added inside a frame are gathered");
      Assert (Editor.Screen_Reader.Node (Guikit.Draw.Role_Pane, -5, -3, 4, 4, "p").X = 0,
              "a node's negative edge clips to 0");

      Nodes.Append (Node_At (Guikit.Draw.Role_List, 0, 0, 100, 100));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 0, 0, 100, 20, "a"));
      Nodes.Append (Node_At (Guikit.Draw.Role_List_Item, 0, 20, 100, 20, "b", Selected => True));
      Nodes.Append (Node_At (Guikit.Draw.Role_Dialog, 0, 0, 100, 100));
      Name_Unnamed_Lists (Nodes, "files");
      Name_Unnamed_Dialogs (Nodes, "palette");
      Focus_Selected_Item (Nodes);
      Assert (To_String (Nodes (1).Name) = "files" and then To_String (Nodes (4).Name) = "palette",
              "unnamed lists and dialogs take the given names");
      Assert (Nodes (3).Focused and then not Nodes (1).Focused and then not Nodes (2).Focused,
              "a focused panel's selected item holds the focus");
      Nodes (3).Selected := False;
      Nodes (3).Focused := False;
      Focus_Selected_Item (Nodes);
      Assert (Nodes (1).Focused, "with nothing selected the list itself holds the focus");
   end Test_Gathering_And_Helpers;

   overriding procedure Register_Tests
     (T : in out Screen_Reader_Test_Case)
   is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Test_Editor_Frame'Access,
         "the frame's window, text area and status bar: roles, names, focus and nesting");
      Register_Routine
        (T, Test_Command_Palette_Frame'Access,
         "the command palette is a named dialog over the text, its results a list");
      Register_Routine
        (T, Test_Request_Routing'Access,
         "requests become clicks, or Up/Down and Enter in a dialog's list");
      Register_Routine
        (T, Test_Gathering_And_Helpers'Access,
         "frame gathering, list and dialog names, and a panel's focus");
   end Register_Tests;

end Editor.Screen_Reader.Tests;
