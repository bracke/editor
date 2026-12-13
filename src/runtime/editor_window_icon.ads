with Glfw.Windows;

--  The editor's window icon, drawn from the SVG the packages install
--  (share/icons/hicolor/scalable/apps/editor.svg). Where the window system takes the icon
--  from elsewhere (Wayland and the Linux menu entry, macOS and the .app, Windows and
--  editor.exe's own resource) GLFW ignores it; X11 shows it.
package Editor_Window_Icon is

   --  Give Window the editor's icon, if its drawing is found and draws.
   --
   --  @param Window GLFW window receiving the icon.
   procedure Set (Window : not null access Glfw.Windows.Window'Class);

end Editor_Window_Icon;
