--  Helpers for the interface text the editor draws on its cell grid.
--
--  The editor's core asks Editor.Localization for its words by key, with the
--  values (names, paths, counts) as arguments, so the text that reaches a
--  surface is already in the user's language and is drawn as it is; nothing
--  is translated at the drawing edge. What is left here: text the code names
--  by catalogue key while keeping its own English (command names, key names),
--  and measuring and cutting UTF-8 text by the cells it takes, so fitting
--  happens on the translated text.
package Editor.Interface_Text is

   --  A text the editor's code names by catalogue key, with its English in
   --  the code: the English in an English locale, or where the catalogue has
   --  no message under Key; otherwise Key's message in the locale.
   --
   --  @param Key Stable localization key.
   --  @param English The text as the code writes it, which the default
   --    catalogue's message under Key repeats.
   --  @param Locale A locale, or "" for the message locale.
   --  @return The text as the locale shows it.
   function Keyed (Key : String; English : String; Locale : String := "") return String;

   --  The number of characters Text takes on the editor's cell grid: one cell
   --  per UTF-8 character, not per byte.
   --
   --  @param Text UTF-8 text.
   --  @return Its width in cells.
   function Columns (Text : String) return Natural;

   --  Text cut to at most Max characters, never inside a UTF-8 character.
   --
   --  @param Text UTF-8 text.
   --  @param Max The most characters to keep.
   --  @return Text's first Max characters.
   function Head (Text : String; Max : Natural) return String;

   --  Text's last characters, at most Max, never cut inside a UTF-8 character.
   --
   --  @param Text UTF-8 text.
   --  @param Max The most characters to keep.
   --  @return Text's last Max characters.
   function Tail (Text : String; Max : Natural) return String;

end Editor.Interface_Text;
