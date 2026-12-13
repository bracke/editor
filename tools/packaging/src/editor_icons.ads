with Imagelib;

--  The editor's icon: one drawing, and the .ico and .icns made from it that are
--  committed beside it -- the Windows build embeds the .ico in editor.exe, and the macOS
--  package puts the .icns in the .app. Paths are relative to the repository's root.
package Editor_Icons is

   --  The drawing, which the Linux packages install as it is.
   Drawing : constant String := "share/icons/hicolor/scalable/apps/editor.svg";

   --  The Windows icon (editor.exe, its shortcuts and its installer).
   Windows_File : constant String := "packaging/windows/editor.ico";

   --  The macOS icon (the .app and its disk image).
   Mac_File : constant String := "packaging/macos/editor.icns";

   --  The Windows icon the drawing gives.
   --
   --  @param Root The repository's root.
   --  @return The .ico's bytes.
   function Windows_Icon (Root : String) return Imagelib.Byte_Array;

   --  The macOS icon the drawing gives.
   --
   --  @param Root The repository's root.
   --  @return The .icns's bytes.
   function Mac_Icon (Root : String) return Imagelib.Byte_Array;

   --  The bytes of a file.
   --
   --  @param Path The file.
   --  @return Its bytes; empty when it does not exist.
   function Read (Path : String) return Imagelib.Byte_Array;

   --  Write bytes to a file, replacing it.
   --
   --  @param Path The file.
   --  @param Data The bytes.
   procedure Write (Path : String; Data : Imagelib.Byte_Array);

end Editor_Icons;
