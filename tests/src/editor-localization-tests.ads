with AUnit.Test_Cases;

--  The interface text: Editor.Localization's catalogues and their fallback,
--  Editor.Interface_Text's translation of the editor's English, and the sizes,
--  numbers and dates Guikit.Display_Text writes for it.
package Editor.Localization.Tests is

   --  The localization test case.
   type Localization_Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   --  @param T The test case.
   --  @return Its name in the test report.
   overriding function Name (T : Localization_Test_Case) return AUnit.Message_String;

   --  @param T The test case whose routines to register.
   overriding procedure Register_Tests (T : in out Localization_Test_Case);

end Editor.Localization.Tests;
