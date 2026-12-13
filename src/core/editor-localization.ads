with Guikit.Locales;
with Guikit.Localization;

--  The editor's user-visible text: its message catalogues (share/editor.catalog,
--  then share/locales/editor-<locale>.catalog as each locale is first used)
--  through guikit's localization (Guikit.Localization, Guikit.Locales), which
--  holds the rules the editor shares with files and archive: which locale the
--  process speaks, a regional catalogue winning over its language's and the
--  language's over the default English, humanize's phrases in the same runtime.
--  This package names the editor's catalogues to it as it is elaborated -- with
--  the application's name, "Editor", as the {app} every message may use and no
--  language translates -- and keeps the editor's names for its calls.
--
--  The editor's code asks for its words here, by key, where it makes them: a
--  status message, a panel's header, a prompt's error come out of the core in
--  the user's language, with their values (a file's name, a count, a line)
--  filled in. Guikit's localization is main-thread only; the editor's build
--  worker makes messages on its own task, so every call here is serialized.
package Editor.Localization is
   pragma Elaborate_Body;

   --  The application's name, which every catalogue message may use as {app}
   --  and which no language translates.
   Application_Name : constant String := "Editor";

   --  A catalogue tag from an operating-system locale name (de_DE.UTF-8 is
   --  de-DE, sr_RS@latin is sr-Latn-RS).
   --
   --  @param Value Locale text such as da_DK.UTF-8.
   --  @return Normalized locale such as da-DK, or en for empty, C, POSIX or a malformed name.
   function Normalize_Locale (Value : String) return String renames Guikit.Locales.Normalize_Locale;

   --  The language subtag of a locale tag, in lower case.
   --
   --  @param Tag A locale tag ("de-AT", "pt_BR").
   --  @return Its language ("de", "pt").
   function Language_Of (Tag : String) return String renames Guikit.Locales.Language_Of;

   --  The message locale: LC_ALL, LC_MESSAGES or LANG, by POSIX's precedence,
   --  then the host's own setting. Worked out once.
   --
   --  @return The normalized locale; en when nothing decides.
   function System_Locale return String renames Guikit.Locales.System_Locale;

   --  The date locale: LC_ALL, LC_TIME or LANG, then the desktop's configured
   --  formats, then the host's setting. Worked out once.
   --
   --  @return The normalized locale; en when nothing decides.
   function System_Time_Locale return String renames Guikit.Locales.System_Time_Locale;

   --  The number locale: LC_ALL, LC_NUMERIC or LANG, then the desktop's
   --  configured formats, then the host's setting. Worked out once.
   --
   --  @return The normalized locale; en when nothing decides.
   function System_Number_Locale return String renames Guikit.Locales.System_Number_Locale;

   --  Forget the remembered locales, so the next call reads the environment
   --  again: for a caller that changed it (a test).
   procedure Reread_Locale_Environment renames Guikit.Locales.Reread_Locale_Environment;

   --  Whether the interface locale reads right to left (Arabic, Persian, Urdu,
   --  Hebrew, Yiddish...). The editor does not mirror its window: its chrome
   --  and its text buffers share one cell grid, and code must not be mirrored.
   --
   --  @return True for a right-to-left interface locale.
   function Layout_Is_Right_To_Left return Boolean renames Guikit.Locales.Layout_Is_Right_To_Left;

   --  The localized text for Key.
   --
   --  @param Key Stable localization key.
   --  @param Locale Requested locale identifier, or empty to use System_Locale.
   --  @return Localized text when known, otherwise Key.
   function Text (Key : String; Locale : String := "") return String;

   --  A named value a message pattern fills in: {Name} in the pattern.
   subtype Argument is Guikit.Localization.Argument;

   --  Named values a message pattern fills in.
   subtype Argument_List is Guikit.Localization.Argument_List;

   --  @param Name The placeholder's name.
   --  @param Value Its value.
   --  @return The argument filling {Name} with Value.
   function Argument_Of (Name : String; Value : String) return Argument renames Guikit.Localization.Argument_Of;

   --  Key's message pattern with Arguments filled in, in Locale's wording.
   --
   --  @param Key Stable localization key of a message pattern.
   --  @param Arguments The values its placeholders name.
   --  @param Locale Requested locale identifier, or empty to use System_Locale.
   --  @return The rendered message, or Key when it cannot be rendered.
   function Text
     (Key       : String;
      Arguments : Argument_List;
      Locale    : String := "")
      return String;

   --  Text (Key, Arguments) for a pattern with one placeholder.
   --
   --  @param Key Stable localization key of a message pattern.
   --  @param Name The placeholder's name: {Name} in the pattern.
   --  @param Value Its value.
   --  @param Locale Requested locale identifier, or empty to use System_Locale.
   --  @return The rendered message, or Key when it cannot be rendered.
   function Text
     (Key    : String;
      Name   : String;
      Value  : String;
      Locale : String := "")
      return String;

   --  "Label: Value" in the locale's punctuation ("Label : Value" in French).
   --
   --  @param Label The label, already localized.
   --  @param Value Its value.
   --  @param Locale Requested locale identifier, or empty to use System_Locale.
   --  @return The pair as the locale writes it.
   function Label_Value
     (Label  : String;
      Value  : String;
      Locale : String := "")
      return String;

   --  Key's plural message rendered with Count as its {count} -- or "" when
   --  neither Locale nor its language has the message.
   --
   --  @param Key Catalogue key of a plural message over a "count" argument.
   --  @param Count The count.
   --  @param Locale Locale identifier, or "" for the system locale.
   --  @return The rendered message, or "".
   function Count_Text
     (Key    : String;
      Count  : Natural;
      Locale : String := "")
      return String;

   --  A count, a line or a column as the locale writes its digits (no
   --  grouping, so a line number reads as the code writes it in English).
   --
   --  @param Value The number.
   --  @param Locale Requested locale identifier, or empty to use the number locale.
   --  @return Value in the locale's digits, with a leading minus when negative.
   function Number (Value : Long_Long_Integer; Locale : String := "") return String;

   --  A count, a line or a column as the locale writes its digits.
   --
   --  @param Value The number.
   --  @param Locale Requested locale identifier, or empty to use the number locale.
   --  @return Value in the locale's digits.
   function Number (Value : Natural; Locale : String := "") return String;

   --  A counted message: One_Key's message when Count is 1, Many_Key's
   --  otherwise, each given Count (in the locale's digits) as its {count}.
   --  Two messages rather than one plural message, so the catalogue checks
   --  compare every argument across languages.
   --
   --  @param One_Key Catalogue key of the message for exactly one.
   --  @param Many_Key Catalogue key of the message for any other count.
   --  @param Count The count.
   --  @param Locale Locale identifier, or "" for the system locale.
   --  @return The rendered message.
   function Counted
     (One_Key  : String;
      Many_Key : String;
      Count    : Natural;
      Locale   : String := "")
      return String;

   --  The English a message shown in the interface locale says: for the code
   --  that recognizes a message the editor made (the status bar groups its
   --  messages by what they report, the message line folds variants of one
   --  report into one wording). A message without values is found among the
   --  catalogue's messages; one with values (a file's name, a count) among
   --  the latest messages Text rendered, as it filled them in.
   --
   --  @param Shown A message as Text rendered it in the interface locale.
   --  @return Its English, or Shown itself when the locale is English or no
   --    message renders as Shown.
   function English_Of (Shown : String) return String;

   --  Whether Key is a message of the default catalogue, so Text renders it
   --  rather than echo the key: for a caller that keeps its own English when
   --  the catalogue was not found.
   --
   --  @param Key Stable localization key.
   --  @return True when the default catalogue holds Key.
   function Has_Text (Key : String) return Boolean;

   --  The folder holding share/editor.catalog, share/locales and share/i18n,
   --  found from the executable (beside it, or above an installed bin/, a
   --  tests/bin/ or a tools/bin/), never from the directory it was started in.
   --
   --  @return The share folder's path.
   function Share_Root return String;

   --  Tell i18n where this program's own copy of its data is: share/i18n
   --  found from the executable's real path. Call once, before any text is
   --  formatted or folded; without the data numbers fall back to plain forms
   --  and names are folded without NFC.
   procedure Locate_Locale_Data;

end Editor.Localization;
