with Guikit.Fonts;

package Editor.Font_Config is

   --  The monospace font to render with.
   --
   --  This was one hardcoded path into /usr/share/fonts, so on macOS and Windows there
   --  was no font at all: the editor would come up unable to draw a character. It is a
   --  probe now, over the places each host actually keeps its fonts, and it returns the
   --  first that exists.
   --
   --  EDITOR_FONT_PATH overrides it, which is how a test or a packager names a font
   --  directly rather than hoping one of these is installed.
   function Font_Path return String;

   --  Choose the font from the settings: Font_Path then answers it, when the
   --  renderer can load it, ahead of the probe (EDITOR_FONT_PATH still first).
   --
   --  @param Path A font file (perhaps File#N), or "" for automatic.
   procedure Set_Chosen (Path : String);

   --  The installed monospaced families the font setting offers, found once.
   --
   --  @return The families by name.
   function Monospace_Families return Guikit.Fonts.Font_Family_Vectors.Vector;

   --  A font setting's name to show: its family's, its file's when the
   --  family is not installed, Automatic for "".
   --
   --  @param Path The setting's font file.
   --  @param Automatic The word for "".
   --  @return The name.
   function Font_Name (Path : String; Automatic : String) return String;

   --  The colour emoji font for this host, or "" when it has none.
   --
   --  Only the layered kind (COLR/CPAL) is looked for: Textrender draws those
   --  from outlines and a palette, needing nothing from the caller, while the
   --  bitmap kinds hold PNGs and want a decoder the editor does not carry.
   function Emoji_Font_Path return String;

   Font_Size_Px : constant Positive := 16;

   Cell_W : constant Positive := 10;
   Cell_H : constant Positive := 18;

   Atlas_Width  : constant Positive := 512;
   Atlas_Height : constant Positive := 512;

end Editor.Font_Config;
