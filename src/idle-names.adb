with Ada.Characters.Handling;

package body Idle.Names is

   use Ada.Characters.Handling;

   --------------
   -- Ada_Name --
   --------------

   function Ada_Name (Name : String) return String is
      Result     : String := Name;
      Word_Start : Boolean := True;
   begin
      for Ch of Result loop
         if Ch = '_' or else Ch = '.' then
            Word_Start := True;
         elsif Is_Letter (Ch) then
            Ch := (if Word_Start then To_Upper (Ch) else To_Lower (Ch));
            Word_Start := False;
         else
            Word_Start := False;
         end if;
      end loop;
      return Result;
   end Ada_Name;

   --------------
   -- File_Key --
   --------------

   function File_Key (Name : String) return String is
      Result : String := Key (Name);
   begin
      for Ch of Result loop
         if Ch = '.' then
            Ch := '-';
         end if;
      end loop;
      return Result;
   end File_Key;

   ----------------
   -- Group_Name --
   ----------------

   function Group_Name (Name : String) return String is
   begin
      for Index in reverse Name'Range loop
         if Name (Index) = '.' then
            return Ada_Name (Name (Name'First .. Index - 1));
         end if;
      end loop;
      return "";
   end Group_Name;

   ---------------------
   -- Is_Ada_Reserved --
   ---------------------

   function Is_Ada_Reserved (Name : String) return Boolean is
      type Word_Access is access constant String;
      Words : constant array (Positive range <>) of Word_Access :=
        [new String'("abort"), new String'("abs"), new String'("abstract"),
         new String'("accept"), new String'("access"), new String'("aliased"),
         new String'("all"), new String'("and"), new String'("array"),
         new String'("at"), new String'("begin"), new String'("body"),
         new String'("case"), new String'("constant"), new String'("declare"),
         new String'("delay"), new String'("delta"), new String'("digits"),
         new String'("do"), new String'("else"), new String'("elsif"),
         new String'("end"), new String'("entry"), new String'("exception"),
         new String'("exit"), new String'("for"), new String'("function"),
         new String'("generic"), new String'("goto"), new String'("if"),
         new String'("in"), new String'("interface"), new String'("is"),
         new String'("limited"), new String'("loop"), new String'("mod"),
         new String'("new"), new String'("not"), new String'("null"),
         new String'("of"), new String'("or"), new String'("others"),
         new String'("out"), new String'("overriding"),
         new String'("package"), new String'("parallel"),
         new String'("pragma"), new String'("private"),
         new String'("procedure"), new String'("protected"),
         new String'("raise"), new String'("range"), new String'("record"),
         new String'("rem"), new String'("renames"), new String'("requeue"),
         new String'("return"), new String'("reverse"), new String'("select"),
         new String'("separate"), new String'("some"), new String'("subtype"),
         new String'("synchronized"), new String'("tagged"),
         new String'("task"), new String'("terminate"), new String'("then"),
         new String'("type"), new String'("until"), new String'("use"),
         new String'("when"), new String'("while"), new String'("with"),
         new String'("xor")];
      Lower : constant String := To_Lower (Name);
   begin
      return (for some Word of Words => Word.all = Lower);
   end Is_Ada_Reserved;

   -----------------
   -- Simple_Name --
   -----------------

   function Simple_Name (Name : String) return String is
   begin
      for Index in reverse Name'Range loop
         if Name (Index) = '.' then
            return Ada_Name (Name (Index + 1 .. Name'Last));
         end if;
      end loop;
      return Ada_Name (Name);
   end Simple_Name;

   ---------
   -- Key --
   ---------

   function Key (Name : String) return String is (To_Lower (Name));

end Idle.Names;
