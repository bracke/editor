with Editor.Render_Packet.Render_Context;
with Guikit.Draw;

--  The screen-reader nodes of the editor's own chrome that no surface draws
--  as a widget: the window itself and the text area.
package Editor.Render_Packet.Screen_Reader_Nodes is

   --  The window: the whole viewport, named by the window's title.
   --
   --  @param Context The frame being built.
   --  @return The window node.
   function Window_Node
     (Context : Editor.Render_Packet.Render_Context.Context) return Guikit.Draw.Accessibility_Node;

   --  The text area: the editor body, named by the document; its
   --  description is the caret's line and column (and how many characters
   --  are selected), then the text of the caret's line. Focused while the
   --  editor holds the keyboard focus.
   --
   --  @param Context The frame being built.
   --  @return The text area node.
   function Text_Area_Node
     (Context : Editor.Render_Packet.Render_Context.Context) return Guikit.Draw.Accessibility_Node;

end Editor.Render_Packet.Screen_Reader_Nodes;
