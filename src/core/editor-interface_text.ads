--  The editor's interface text as the user's language shows it.
--
--  The editor's core speaks English: its status messages, panel headers and
--  prompts are assembled as English text, and much of its logic reads them
--  back (a message is normalized, compared, recognized). Translating them where
--  they are made would change what that logic reads, so they are translated
--  where they are shown, here: the surfaces that draw the interface's own words
--  pass them through Shown just before drawing, and never pass a file's text, a
--  name or a compiler's output.
--
--  Shown finds the text among the default catalogue's ui.* messages: a message
--  without placeholders by its exact English text, a message with {name}
--  placeholders as a template whose placeholders each stand for a non-empty run
--  (the run's digits shown in the locale's digits, and a run that is itself a
--  ui.* message shown in its translation). The message's translation is then
--  rendered with those values through Editor.Localization, with its regional,
--  language and English fallback. Text no ui.* message matches is shown as it
--  is. Results are remembered, so asking on every frame is cheap.
--  Main-thread only, like Editor.Localization.
package Editor.Interface_Text is

   --  English interface text as the user's locale shows it.
   --
   --  @param English The text as the editor's core made it.
   --  @param Locale A locale, or "" for the message locale.
   --  @return Its translation, or English itself when no ui.* message matches
   --    or the locale is English.
   function Shown (English : String; Locale : String := "") return String;

   --  Shown for each part of a line the editor joins from parts ("Ln 4, Col 2
   --  | No project open. | Diagnostics: none"), the separators kept.
   --
   --  @param English The joined line as the editor's core made it.
   --  @param Separator What joins its parts.
   --  @param Locale A locale, or "" for the message locale.
   --  @return The line with each part as the locale shows it.
   function Shown_Parts (English : String; Separator : String := " | "; Locale : String := "") return String;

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

end Editor.Interface_Text;
