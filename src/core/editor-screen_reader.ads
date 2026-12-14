with Guikit.Draw;

--  What the editor's window shows, for a screen reader: the accessibility
--  nodes (Guikit.Draw.Accessibility_Node) its surfaces append while the
--  render packet is built, gathered here as one frame's nodes, and the rule
--  that turns a screen reader's request for one of them back into the click
--  or keys the editor already understands.
--
--  The runtime publishes Frame_Nodes through Guikit.Accessibility.Session
--  after each pass; the nodes nest by their rectangles there. Names come from
--  the editor's catalogue or from data (file names, symbols, field text).
package Editor.Screen_Reader is

   subtype Node_Vector is Guikit.Draw.Accessibility_Node_Vectors.Vector;

   --  Start gathering a frame's nodes, dropping the last frame's: the render
   --  packet builder calls it before its surfaces draw.
   procedure Begin_Frame;

   --  Stop gathering; Frame_Nodes keeps what was gathered. A surface drawn
   --  outside a frame (a test building one surface) adds nothing.
   procedure End_Frame;

   --  Append a surface's nodes to the frame being gathered.
   --
   --  @param Nodes The surface's nodes, in reading order.
   procedure Add (Nodes : Node_Vector);

   --  Append one node to the frame being gathered.
   --
   --  @param Node The node.
   procedure Add (Node : Guikit.Draw.Accessibility_Node);

   --  The last frame's nodes, in reading order: the window first.
   --
   --  @return The nodes gathered between the last Begin_Frame and End_Frame.
   function Frame_Nodes return Node_Vector;

   --  A node over a rectangle, clipped to non-negative pixels.
   --
   --  @param Role What the node is.
   --  @param X Left edge in framebuffer pixels (negative clips to 0).
   --  @param Y Top edge in framebuffer pixels (negative clips to 0).
   --  @param Width Width in pixels.
   --  @param Height Height in pixels.
   --  @param Name The name a screen reader speaks.
   --  @param Description What it says after the name.
   --  @param Selected Chosen item, current tab, pressed button.
   --  @param Focused Holds the keyboard focus.
   --  @param Enabled Can be used.
   --  @return The node.
   function Node
     (Role        : Guikit.Draw.Accessibility_Role;
      X, Y        : Integer;
      Width       : Natural;
      Height      : Natural;
      Name        : String;
      Description : String := "";
      Selected    : Boolean := False;
      Focused     : Boolean := False;
      Enabled     : Boolean := True) return Guikit.Draw.Accessibility_Node;

   --  Name every list without a name (a guikit list panel drawn without a
   --  title).
   --
   --  @param Nodes A surface's nodes.
   --  @param Name The lists' name.
   procedure Name_Unnamed_Lists (Nodes : in out Node_Vector; Name : String);

   --  Name every dialog without a name (guikit's command palette panel).
   --
   --  @param Nodes A surface's nodes.
   --  @param Name The dialogs' name.
   procedure Name_Unnamed_Dialogs (Nodes : in out Node_Vector; Name : String);

   --  Give a list's keyboard focus to its selected item, or to the list
   --  itself when no item is selected: for a panel that holds the focus.
   --
   --  @param Nodes A surface's nodes; its first list is the one focused.
   procedure Focus_Selected_Item (Nodes : in out Node_Vector);

   --  What a screen reader asked of a node (A11y.Hosts.Request_Kind).
   type Request_Kind is (Activate_Request, Focus_Request, Select_Request);

   --  How the editor carries a request out: a click at X, Y; or Steps
   --  presses of Down (Up when negative) in the focused list; then Enter
   --  when Then_Enter. No_Action does nothing.
   type Action_Kind is (No_Action, Click, Move_Selection);

   --  A request, as input the editor already handles.
   type Action is record
      Kind       : Action_Kind := No_Action;
      X          : Natural := 0;
      Y          : Natural := 0;
      Steps      : Integer := 0;
      Then_Enter : Boolean := False;
   end record;

   --  The input a request stands for. A tab, and a list item outside a
   --  dialog (file tree, outline, problems), is clicked at its centre; a
   --  button and a check box are clicked when activated. A list item in a
   --  dialog (command palette, quick open, open buffers), whose rows a click
   --  does not choose, is reached with Up and Down from the selected one,
   --  and activating it presses Enter after. Anything else does nothing.
   --
   --  @param Nodes The frame's nodes the request was made against.
   --  @param Node The node's index in them (1-based).
   --  @param Kind What was asked.
   --  @return The input to send.
   function Action_For (Nodes : Node_Vector; Node : Natural; Kind : Request_Kind) return Action;

end Editor.Screen_Reader;
