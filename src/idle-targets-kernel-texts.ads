with Syn;
with Syn.Factory;

with Idle.Syntax;
with Idle.Targets.Kernel.Support;

private package Idle.Targets.Kernel.Texts is

   --  The canonical text of a type (idle#118, Rose ADR 0049), for the
   --  user and host targets. The package of an interface declares, for
   --  each of its records, enumerations and types with a unit:
   --
   --    function Image (Item : T) return String;
   --    function Value (Text : String) return T;
   --
   --  Image gives the canonical text: a JSON object for a record, the
   --  literal in lower case as a JSON string for an enumeration, and the
   --  number for a type with a unit. Value reads it back, and raises
   --  Rose.Lists.Format_Error if it can't. A record's go through Rose's
   --  Rose.Lists.Text, with its field table, and the others through
   --  Rose.Lists.Values, so that the text is the same as the shell's.

   Generated_Names : constant Idle.Syntax.String_Vectors.Vector :=
     ["Image", "Value"];
   --  The names that a package with texts declares.

   function Is_Text_Type
     (Owner : Idle.Syntax.Interface_Declaration;
      Item  : Idle.Syntax.Type_Declaration)
      return Boolean;
   --  True if Item, a type of Owner, has Image and Value: a record, an
   --  enumeration, or a range or derived type with a unit, of its own or
   --  its parent's.

   function Has_Texts
     (Owner : Idle.Syntax.Interface_Declaration)
      return Boolean
   is (for some Item of Owner.Types => Is_Text_Type (Owner, Item));

   function Declarations
     (F     : in out Syn.Factory.Factory;
      Owner : Idle.Syntax.Interface_Declaration)
      return Syn.Node_Array;
   --  Image and Value for each type of Owner that has them, in the order
   --  the types are declared.

   procedure Add_Bodies
     (F            : in out Syn.Factory.Factory;
      Owner        : Idle.Syntax.Interface_Declaration;
      Spec_Context : Support.Context_List;
      Context      : in out Support.Context_List;
      Add          : not null access procedure
                       (Key  : String;
                        Item : not null Syn.Node_Access));
   --  Add the bodies of Image and Value for each type of Owner that has
   --  them, with Add, and the units they need to Context, unless the
   --  package's spec, whose context is Spec_Context, names them.

end Idle.Targets.Kernel.Texts;
