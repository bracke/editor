with Interfaces.C;
with Interfaces.C.Strings;

--  The editor's command-line text, in the user's language: the help, the usage
--  line and what was wrong with an argument. main.c parses the arguments and
--  calls these. The option names themselves are identifiers and never
--  translated.
package Editor_Cli is

   --  Print the help text.
   --
   --  @param To_Standard_Error Nonzero to write it to standard error (after an
   --    argument error), zero for standard output (--help).
   procedure Print_Help (To_Standard_Error : Interfaces.C.int)
     with Export, Convention => C, External_Name => "editor_print_help";

   --  Print what was wrong with an argument, on standard error.
   --
   --  @param Kind 1: an option's value is missing; 2: a project path was given
   --    twice; 3: an option's value is not a whole number from 1 to 1000000;
   --    4: an argument is not an option the editor knows.
   --  @param Value The option or argument concerned.
   procedure Print_Argument_Error
     (Kind  : Interfaces.C.int;
      Value : Interfaces.C.Strings.chars_ptr)
     with Export, Convention => C, External_Name => "editor_print_argument_error";

   --  The help text.
   --
   --  @param Locale A locale, or "" for the message locale.
   --  @return The help, one line per option, without a final line end.
   function Help_Text (Locale : String := "") return String;

end Editor_Cli;
