with Ada.Strings.Unbounded;

with Syn;
with Syn.Factory;
with Syn.Units;

with Idle.Hierarchy;
with Idle.Names;
with Idle.Targets.Kernel.Support;
with Idle.Targets.Kernel.Types;

package body Idle.Targets.Kernel.Client is

   use Ada.Strings.Unbounded;
   use Idle.Targets.Kernel.Support;
   use type Syn.Node_Access;
   use type Syn.Node_Array;
   use type Idle.Targets.Kernel.Types.Word_Position;

   System_Calls : constant String := "Rose.System_Calls.";

   --------------
   -- Generate --
   --------------

   procedure Generate
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String;
      Target           : Idle.Targets.Target)
   is
      User         : constant Boolean := Target = User_Target;
      --  The user target, whose client type implements the interface's
      --  object type, and raises an exception when a call fails.
      Ada_Name     : constant String :=
        Idle.Names.Ada_Name (To_String (Item.Name));
      Package_Name : constant String :=
        "Rose.Interfaces." & Ada_Name & ".Client";
      Client_Type  : constant String :=
        Idle.Names.Simple_Name (Ada_Name) & "_Client";
      Subprograms  : constant Idle.Syntax.Subprogram_Vectors.Vector :=
        Support.Subprograms (Item);
      Ancestors    : constant Idle.Hierarchy.Interface_Vectors.Vector :=
        Idle.Hierarchy.Ancestors (Item);
      Resource     : constant Boolean := Is_Resource (Item);
      --  True if Item's objects are released (Rose ADR 0010).

      F            : Syn.Factory.Factory;
      Spec_Context : Context_List;
      Body_Context : Context_List;
      Uses_Words   : Boolean := False;
      --  True if the body converts values to Rose.Words types.
      Tests_Zero   : Boolean := False;
      --  True if the body compares a data word with zero.
      Tests_Error  : Boolean := False;
      --  For the user target, True if the body checks the error of an
      --  invocation (Raise_On_Error).
      Raises_Failure : Boolean := False;
      --  True if the body raises Invocation_Error with the reason of an
      --  error reply (Raise_On_Error).
      Public_Part  : Node_List;
      Components   : Node_List;
      Body_Specs   : Node_List;
      --  For the user target, the specs of the body's own subprograms.
      Bodies       : Body_List;

      function Sent_Cap
        (Index : not null Syn.Node_Access)
         return not null Syn.Node_Access
      is (F.New_Call
            ("Rose.Invocation.Sent_Cap",
             [F.New_Name ("Params"), Index]));
      --  Params.Caps (Index), or the null cap if it wasn't
      --  sent, so that a missing cap is null rather than whatever
      --  was in the slot (rose#892).

      function Call
        (Name      : String;
         Arguments : Syn.Node_Array := Syn.No_Nodes)
         return not null Syn.Node_Access;
      --  A procedure call statement.

      function Cap_Getter (Name : String) return String
      is ("Get_" & Name & "_Cap");
      --  The function that returns the cap of the subprogram Name.

      function Ancestor_Cap
        (Ancestor : Idle.Syntax.Interface_Declaration)
         return String
      is (Idle.Names.Simple_Name (To_String (Ancestor.Name))
          & "_Interface_Cap");
      --  For the user target, the component that keeps the interface cap
      --  of Ancestor, once it has been asked for.

      function Load_If_Closed return not null Syn.Node_Access
      is (F.New_If
            (Condition => F.New_Unary ("not", F.New_Name ("Item.Is_Open")),
             Then_Part => [Call ("Load", [F.New_Name ("Item")])]));
      --  For the user target: get the caps of the subprograms, if Item
      --  does not have them yet.

      function Raise_On_Error (What : String) return Syn.Node_Array;
      --  For the user target: if the invocation in Params failed, raise
      --  Rose.Interfaces.Objects.Interrupted if it failed with
      --  Interrupted, because the program handles Interrupt and one
      --  cancelled or refused it (rose#1076), and Invocation_Error
      --  otherwise. Two if statements, rather than one inside the
      --  other, so that the message fits on the line as it did before.

      function Client_Package (Info : Types.Type_Info) return String;
      --  The client package of the interface Info, or "" if it is this
      --  interface.

      function Client_Type_Of (Info : Types.Type_Info) return String;
      --  The Ada type of Info in the client: the type itself, or for an
      --  interface its client type.

      function Client_Components return Syn.Node_Array;
      --  The components of the client type: whether it is open, its
      --  interface cap, and a cap for each subprogram.

      function Client_Parameter
        (Mode : Syn.Parameter_Mode := Syn.In_Mode)
         return not null Syn.Node_Access;
      --  The client object as the first parameter of a subprogram.

      function Item_Parameter return not null Syn.Node_Access;
      --  The client object as the first parameter of the subprogram of a
      --  member: Item, or for the user target an in out Item, as the
      --  object type declares it.

      function Bind_Aggregate return String;
      --  An aggregate of the endpoint id constants of the subprograms, in
      --  the order of their index constants.

      function Load_Declarations return Syn.Node_Array;
      function Load_Statements
        (Interface_Cap : String;
         Client        : String)
         return Syn.Node_Array;
      --  Get the caps of the subprograms from the interface cap named
      --  Interface_Cap, and put each in its component of the client
      --  object named Client. An invocation carries at most
      --  Rose.Invocation.Max_Capabilities caps (Rose #234), so they come
      --  in pages: the words 0 (the subprograms, not an ancestor), the
      --  index of the first cap of the page, and the number of caps
      --  wanted. Load_Declarations are the
      --  objects that Load_Statements use. For the user target, a failed
      --  invocation raises Invocation_Error. For the kernel target, it
      --  sets Last_Error, and the caps not received are null; Open then
      --  leaves the client closed (#184). An interface without
      --  subprograms needs neither.

      procedure Add_Cap_Functions;
      procedure Add_Close (Close_Name : String; Release_First : Boolean);
      --  Close, which releases a resource first, or Forget, which doesn't.
      procedure Add_Error_Functions;
      procedure Add_From_Cap;
      procedure Add_Getters;
      procedure Add_Load;
      procedure Add_Open;
      procedure Add_Open_Cap_Set;
      procedure Add_Subprogram (Member : Idle.Hierarchy.Member);

      procedure Use_Type
        (Info      : Types.Type_Info;
         Is_Out    : Boolean := False;
         Is_Result : Boolean := False;
         Decoded   : Boolean := False);
      --  Add what the client needs to name values of type Info, an out
      --  parameter if Is_Out, or the function result if Is_Result.
      --  Decoded is True for a value that the client reads from the
      --  reply: a result, and an out or in out parameter. For
      --  the user target, the spec names an interface by its object
      --  type, or for an out interface by its client, through a limited
      --  with clause, so that two clients can name each other; the body
      --  opens a client of the interface for an out interface or a
      --  result.

      procedure Write_Conversions;

      -----------------------
      -- Add_Cap_Functions --
      -----------------------

      --  For the user target: the client's cap for each interface that
      --  its object type implements. Its own is its interface cap. That of
      --  the Nth ancestor is asked for with the word N, as the kernel
      --  target's conversions ask for it, the first time it is needed,
      --  and kept.

      procedure Add_Cap_Functions is

         function Specification
           (Interface_Name : String)
            return not null Syn.Node_Access
         is (F.New_Function
               (Cap_Function (Interface_Name), F.New_Name (Capability_Name),
                [F.New_Parameter
                   ("Item", F.New_Name (Client_Type), Syn.In_Out_Mode)],
                Indicator => Syn.Is_Overriding));

         Own   : constant not null Syn.Node_Access :=
           Specification (To_String (Item.Name));
         Index : Natural := 0;

      begin
         Public_Part.Append (Own);
         Bodies.Add
           (Cap_Function (To_String (Item.Name)),
            F.New_Expression_Function
              (Own, F.New_Name ("Item.Interface_Cap")));

         for Ancestor of Ancestors loop
            Index := Index + 1;
            declare
               Ancestor_Name : constant String := To_String (Ancestor.Name);
               Component     : constant not null Syn.Node_Access :=
                 F.New_Name ("Item." & Ancestor_Cap (Ancestor));
               Ancestor_Spec : constant not null Syn.Node_Access :=
                 Specification (Ancestor_Name);
               Params        : constant not null Syn.Node_Access :=
                 F.New_Name ("Params");
               Null_Cap      : constant not null Syn.Node_Access :=
                 F.New_Name ("Rose.Capabilities.Null_Capability");
            begin
               Public_Part.Append (Ancestor_Spec);
               Bodies.Add
                 (Cap_Function (Ancestor_Name),
                  F.New_Subprogram_Body
                    (Specification => Ancestor_Spec,
                     Declarations  =>
                       [F.New_Use
                          ("Rose.Capabilities.Capability", Use_Type => True),
                        F.New_Object
                          ("Params", F.New_Name (Record_Name),
                           Is_Aliased => True)],
                     Statements    =>
                       [F.New_If
                          (Condition =>
                             F.New_Binary
                               (F.New_Binary (Component, "=", Null_Cap),
                                "and then",
                                F.New_Binary
                                  (F.New_Name ("Item.Interface_Cap"), "/=",
                                   Null_Cap)),
                           Then_Part =>
                             [Call (System_Calls & "Initialize_Send",
                                    [Params,
                                     F.New_Name ("Item.Interface_Cap")]),
                              Call (System_Calls & "Send_Word",
                                    [Params,
                                     F.New_Call
                                       ("Natural",
                                        [F.New_Integer_Literal
                                           (Long_Long_Long_Integer
                                              (Index))])]),
                              Call (System_Calls & "Receive_Caps",
                                    [Params, F.New_Integer_Literal (1)]),
                              Call (System_Calls & "Invoke_Capability",
                                    [Params])]
                             & Raise_On_Error (Cap_Function (Ancestor_Name))
                             & [F.New_Assignment
                                  (Component,
                                   Sent_Cap (F.New_Integer_Literal (0)))]),
                        F.New_Return (Component)]));
            end;
         end loop;
      end Add_Cap_Functions;

      ---------------
      -- Add_Close --
      ---------------

      --  Close deletes the client's caps. For a resource it releases the
      --  object first (Rose ADR 0010). Forget, which only a resource's
      --  client has, deletes the caps without releasing it: the client
      --  has handed the object to someone else, who releases it (rose#403).
      --
      --  On the user target, a Release that fails with Invocation_Error
      --  doesn't stop Close: the object has been released already, whose
      --  server then rescinds its caps, or can't be reached, and the
      --  caps are deleted either way (#182). Interrupted still
      --  propagates, with the caps kept, since the object may not have
      --  been released and Close can be called again.

      procedure Add_Close (Close_Name : String; Release_First : Boolean) is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure (Close_Name, [Client_Parameter (Syn.In_Out_Mode)]);

         function Delete (Cap : String) return Syn.Node_Array
         is ([Call (System_Calls & "Delete_Cap",
                    [F.New_Name ("Client." & Cap)])]);
         --  Delete the cap Client.Cap.

         Statements : Node_List;
         Own_Caps   : Node_List;
      begin
         if Release_First then
            --  A resource is released first (Rose ADR 0010). A user-target
            --  client that has made no call has only its interface cap,
            --  and gets the others in Release.
            Statements.Append
              (F.New_If
                 (Condition =>
                    (if User
                     then F.New_Binary
                            (F.New_Name ("Client.Is_Open"), "or else",
                             F.New_Binary
                               (F.New_Name ("Client.Interface_Cap"), "/=",
                                F.New_Name
                                  ("Rose.Capabilities.Null_Capability")))
                     else F.New_Name ("Client.Is_Open")),
                  Then_Part =>
                    (if User
                     then [F.New_Block
                             (Statements =>
                                [Call ("Release", [F.New_Name ("Client")])],
                              Handlers   =>
                                [F.New_Handler
                                   (Statements => [F.New_Null_Statement],
                                    Exceptions =>
                                      [F.New_Name
                                         ("Rose.Interfaces.Objects"
                                          & ".Invocation_Error")])])]
                     else [Call ("Release", [F.New_Name ("Client")])])));
         end if;

         for Subprogram of Subprograms loop
            for Statement of Delete (Name (Subprogram)) loop
               Own_Caps.Append (Statement);
            end loop;
         end loop;

         if User then
            --  The caps of the subprograms, and of the ancestors, are
            --  there only if they were asked for.
            Statements.Append
              (F.New_If
                 (Condition => F.New_Name ("Client.Is_Open"),
                  Then_Part => Own_Caps.To_Array));
            Statements.Append
              (F.New_Assignment
                 (F.New_Name ("Client.Is_Open"), F.New_Name ("False")));
            for Ancestor of Ancestors loop
               Statements.Append
                 (F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Client." & Ancestor_Cap (Ancestor)),
                          "/=",
                          F.New_Name ("Rose.Capabilities.Null_Capability")),
                     Then_Part =>
                       Delete (Ancestor_Cap (Ancestor))
                       & [F.New_Assignment
                            (F.New_Name
                               ("Client." & Ancestor_Cap (Ancestor)),
                             F.New_Name
                               ("Rose.Capabilities.Null_Capability"))]));
            end loop;
         else
            Statements.Append
              (F.New_Assignment
                 (F.New_Name ("Client.Is_Open"), F.New_Name ("False")));
            for Statement of Own_Caps.To_Array loop
               Statements.Append (Statement);
            end loop;
         end if;
         for Statement of Delete ("Interface_Cap") loop
            Statements.Append (Statement);
         end loop;

         Public_Part.Append (Specification);
         Bodies.Add
           (Close_Name,
            F.New_Subprogram_Body
              (Specification => Specification,
               Declarations  =>
                 (if User
                    and then (Release_First or else not Ancestors.Is_Empty)
                  then [F.New_Use ("Rose.Capabilities.Capability",
                                   Use_Type => True)]
                  else Syn.No_Nodes),
               Statements    => Statements.To_Array));
      end Add_Close;

      -------------------------
      -- Add_Error_Functions --
      -------------------------

      procedure Add_Error_Functions is
         Has_Error : constant not null Syn.Node_Access :=
           F.New_Function ("Has_Error", F.New_Name ("Boolean"));
         Get_Last_Error : constant not null Syn.Node_Access :=
           F.New_Function ("Get_Last_Error",
                           F.New_Name ("Rose.Invocation.Invocation_Error"));
      begin
         Spec_Context.Add ("Rose.Invocation");
         Public_Part.Append (Has_Error);
         Public_Part.Append (Get_Last_Error);
         Bodies.Add
           ("Has_Error",
            F.New_Expression_Function
              (Has_Error,
               F.New_Binary (F.New_Name ("Last_Error"), "/=",
                             F.New_Name ("Rose.Invocation.OK"))));
         Bodies.Add
           ("Get_Last_Error",
            F.New_Expression_Function
              (Get_Last_Error, F.New_Name ("Last_Error")));
      end Add_Error_Functions;

      ------------------
      -- Add_From_Cap --
      ------------------

      --  For the user target: a client opened from an interface cap, as
      --  Open opens one, which an interface result is built from.

      procedure Add_From_Cap is
         Specification : constant not null Syn.Node_Access :=
           F.New_Function
             ("From_Cap", F.New_Name (Client_Type),
              [F.New_Parameter ("Cap", F.New_Name (Capability_Name))]);
         Aggregate     : constant String :=
           "(Interface_Cap => Cap, others => <>)";
         Fits          : constant Boolean :=
           Client_Type'Length + Aggregate'Length + 10 <= 79;
         --  The expression is raw text, which Syn can't break, so it is
         --  broken here if "   is (" and it, with "'" and ");", would
         --  be too long.
      begin
         Public_Part.Append (Specification);
         Bodies.Add
           ("From_Cap",
            F.New_Expression_Function
              (Specification,
               F.New_Raw
                 (Client_Type & "'"
                  & (if Fits then "" else ASCII.LF & "      ")
                  & Aggregate)));
      end Add_From_Cap;

      -----------------
      -- Add_Getters --
      -----------------

      procedure Add_Getters is

         procedure Add_Getter (Name, Component : String);

         procedure Add_Has (Component : String);
         --  Has_<Component>_Operation: True if the server has the
         --  subprogram Component, whose cap is null if the interface was
         --  bound and the server doesn't have it (Rose ADR 0075, section
         --  3). For the user target, the caps are got first.

         ----------------
         -- Add_Getter --
         ----------------

         procedure Add_Getter (Name, Component : String) is
            Loads : constant Boolean :=
              User and then Component /= "Interface_Cap";
            --  For the user target, the caps of the subprograms are got
            --  first, if the client does not have them yet.
            Specification : constant not null Syn.Node_Access :=
              F.New_Function
                (Name, F.New_Name (Capability_Name),
                 [(if Loads
                   then F.New_Parameter
                          ("Item", F.New_Name (Client_Type),
                           Syn.In_Out_Mode)
                   else Client_Parameter)]);
         begin
            Public_Part.Append (Specification);
            if Loads then
               Bodies.Add
                 (Name,
                  F.New_Subprogram_Body
                    (Specification => Specification,
                     Statements    =>
                       [Load_If_Closed,
                        F.New_Return (F.New_Name ("Item." & Component))]));
            else
               Bodies.Add
                 (Name,
                  F.New_Expression_Function
                    (Specification, F.New_Name ("Item." & Component)));
            end if;
         end Add_Getter;

         -------------
         -- Add_Has --
         -------------

         procedure Add_Has (Component : String) is
            Name          : constant String :=
              "Has_" & Component & "_Operation";
            Specification : constant not null Syn.Node_Access :=
              F.New_Function
                (Name, F.New_Name ("Boolean"),
                 [(if User
                   then F.New_Parameter
                          ("Item", F.New_Name (Client_Type),
                           Syn.In_Out_Mode)
                   else Client_Parameter)]);
            Has_Cap       : constant not null Syn.Node_Access :=
              F.New_Call
                ("Rose.Capabilities.""/=""",
                 [F.New_Name ("Item." & Component),
                  F.New_Name ("Rose.Capabilities.Null_Capability")]);
         begin
            Public_Part.Append (Specification);
            if User then
               Bodies.Add
                 (Name,
                  F.New_Subprogram_Body
                    (Specification => Specification,
                     Statements    =>
                       [Load_If_Closed, F.New_Return (Has_Cap)]));
            else
               Bodies.Add
                 (Name, F.New_Expression_Function (Specification, Has_Cap));
            end if;
         end Add_Has;

      begin
         Add_Getter ("Get_Interface_Cap", "Interface_Cap");
         for Subprogram of Subprograms loop
            Add_Getter (Cap_Getter (Name (Subprogram)), Name (Subprogram));
            Add_Has (Name (Subprogram));
         end loop;
      end Add_Getters;

      --------------
      -- Add_Load --
      --------------

      --  For the user target: get the caps of the subprograms from the
      --  interface cap, which Add_Open does for the kernel target. A
      --  client gets them on its first call, so that opening one is not
      --  an invocation: a server that receives an object of its caller
      --  cannot invoke it while the caller waits for the reply.

      procedure Add_Load is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Load",
              [F.New_Parameter
                 ("Item", F.New_Name (Client_Type), Syn.In_Out_Mode)]);
      begin
         Body_Specs.Append (Specification);
         Bodies.Add
           ("Load",
            F.New_Subprogram_Body
              (Specification => Specification,
               Declarations  => Load_Declarations,
               Statements    =>
                 Load_Statements ("Item.Interface_Cap", "Item")
                 & [F.New_Assignment
                      (F.New_Name ("Item.Is_Open"), F.New_Name ("True"))]));
      end Add_Load;

      --------------
      -- Add_Open --
      --------------

      --  Invoking the interface cap returns a cap for each subprogram, at
      --  the position given by its index constant in the interface
      --  package, a page at a time (see Load_Statements).

      procedure Add_Open is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Open",
              [Client_Parameter (Syn.Out_Mode),
               F.New_Parameter ("Interface_Cap",
                                F.New_Name (Capability_Name))]);
      begin
         Public_Part.Append (Specification);
         if User then
            Bodies.Add
              ("Open",
               F.New_Subprogram_Body
                 (Specification => Specification,
                  Statements    =>
                    [F.New_Assignment
                       (F.New_Name ("Client.Is_Open"), F.New_Name ("False")),
                     F.New_Assignment
                       (F.New_Name ("Client.Interface_Cap"),
                        F.New_Name ("Interface_Cap"))]
                    & [for Ancestor of Ancestors =>
                         F.New_Assignment
                           (F.New_Name ("Client." & Ancestor_Cap (Ancestor)),
                            F.New_Name
                              ("Rose.Capabilities.Null_Capability"))]));
            return;
         end if;
         Bodies.Add
           ("Open",
            F.New_Subprogram_Body
              (Specification => Specification,
               Declarations  => Load_Declarations,
               Statements    =>
                 [F.New_Assignment
                    (F.New_Name ("Client.Is_Open"), F.New_Name ("False")),
                  F.New_Assignment
                    (F.New_Name ("Client.Interface_Cap"),
                     F.New_Name ("Interface_Cap")),
                  F.New_Assignment
                    (F.New_Name ("Last_Error"),
                     F.New_Name ("Rose.Invocation.OK"))]
                 & Load_Statements ("Interface_Cap", "Client")
                 & [F.New_Assignment
                      (F.New_Name ("Client.Is_Open"),
                       F.New_Binary
                         (F.New_Name ("Last_Error"), "=",
                          F.New_Name ("Rose.Invocation.OK")))]));
         --  A client that the interface cap refused is left closed, with
         --  Last_Error saying why, so that Close doesn't release it
         --  through caps it never got (#184).
      end Add_Open;

      ----------------------
      -- Add_Open_Cap_Set --
      ----------------------

      --  Open a client from caps that the caller already has, one for
      --  each subprogram, without an interface cap. Client is an out
      --  parameter passed by reference, so every component is set: an
      --  interface cap left from before would be deleted again by Close,
      --  after its number may name another cap (#135).

      procedure Add_Open_Cap_Set is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Open_Cap_Set",
              [Client_Parameter (Syn.Out_Mode)]
              & [for Subprogram of Subprograms =>
                   F.New_Parameter
                     (Name (Subprogram), F.New_Name (Capability_Name))]);
      begin
         Public_Part.Append (Specification);
         Bodies.Add
           ("Open_Cap_Set",
            F.New_Subprogram_Body
              (Specification => Specification,
               Statements    =>
                 [F.New_Assignment
                    (F.New_Name ("Client.Interface_Cap"),
                     F.New_Name ("Rose.Capabilities.Null_Capability"))]
                 & [for Subprogram of Subprograms =>
                      F.New_Assignment
                        (F.New_Name ("Client." & Name (Subprogram)),
                         F.New_Name (Name (Subprogram)))]
                 & [F.New_Assignment
                      (F.New_Name ("Client.Is_Open"),
                       F.New_Name ("True"))]));
      end Add_Open_Cap_Set;

      --------------------
      -- Add_Subprogram --
      --------------------

      --  Words are sent in data words and caps in cap slots, each in the
      --  order of the parameters; a string or array travels in the
      --  invocation buffer. The reply holds the out values, in order,
      --  then the function result: words and string lengths in data
      --  words, and caps and interfaces in cap slots. An interface is
      --  opened as a client of that interface. A string is copied from
      --  the buffer, and its length is its data word in the reply.

      procedure Add_Subprogram (Member : Idle.Hierarchy.Member) is
         use all type Types.Category;
         use type Idle.Syntax.Parameter_Mode;

         Subprogram      : Idle.Syntax.Subprogram renames Member.Subprogram;
         Subprogram_Name : constant String := Name (Subprogram);
         Result          : constant Types.Type_Info :=
           (if Subprogram.Is_Function
            then Types.Resolve (Member.Owner, Subprogram.Result, User)
            else (others => <>));
         Returns_String  : constant Boolean :=
           Subprogram.Is_Function and then Result.Category = String_Value;
         Returns_Record  : constant Boolean :=
           Subprogram.Is_Function and then Result.Category = Record_Value;
         --  A record result is decoded from the reply buffer, and its
         --  length is a data word (idle#113).
         Packed          : constant Boolean :=
           Types.Packs_Buffers (Member.Owner, Subprogram);
         --  The in strings and arrays are items in the buffer (idle#58).

         function Info
           (Parameter : Idle.Syntax.Parameter)
            return Types.Type_Info
         is (Types.Resolve (Member.Owner, Parameter.Of_Type, User));

         function Mode
           (Parameter : Idle.Syntax.Parameter)
            return Syn.Parameter_Mode
         is (case Parameter.Mode is
                when Idle.Syntax.In_Mode     => Syn.In_Mode,
                when Idle.Syntax.Out_Mode    => Syn.Out_Mode,
                when Idle.Syntax.In_Out_Mode => Syn.In_Out_Mode);

         function Params return not null Syn.Node_Access
         is (F.New_Name ("Params"));

         function Reply_Word
           (Index : Types.Word_Position)
            return not null Syn.Node_Access;
         --  The data word Index of the reply, as a length.

         function Received_Record
           (Info  : Types.Type_Info;
            Index : Types.Word_Position;
            Using : not null access function
                      (Decoded : not null Syn.Node_Access)
                       return not null Syn.Node_Access)
            return not null Syn.Node_Access;
         --  A block that copies the encoding of a record of type Info from
         --  the reply buffer, whose length is the data word Index, and
         --  does what Using makes of the decoded record.

         function Profile return Syn.Node_Array;
         --  The parameters, with a length after each out or in out
         --  string.

         -------------
         -- Profile --
         -------------

         function Profile return Syn.Node_Array is
            Result : Node_List;
         begin
            for Parameter of Subprogram.Parameters loop
               if User and then Info (Parameter).Category = Interface_Value
               then
                  --  An object of the interface, or a client for an out
                  --  interface, which is opened from the cap in the reply.
                  Result.Append
                    (F.New_Parameter
                       (Name (Parameter),
                        F.New_Name
                          (if Parameter.Mode = Idle.Syntax.Out_Mode
                           then Client_Type_Of (Info (Parameter))
                           else Types.Object_Class (Info (Parameter))),
                        Syn.In_Out_Mode));
               elsif User
                 and then Info (Parameter).Category = String_Value
                 and then Parameter.Mode /= Idle.Syntax.In_Mode
               then
                  --  A text, which the client sets from the reply.
                  Result.Append
                    (F.New_Parameter
                       (Name (Parameter), F.New_Name (Text_Name),
                        Mode (Parameter)));
               else
                  Result.Append
                    (F.New_Parameter
                       (Name (Parameter),
                        F.New_Name (Client_Type_Of (Info (Parameter))),
                        Mode (Parameter)));
               end if;
               if Info (Parameter).Category = String_Value
                 and then Parameter.Mode /= Idle.Syntax.In_Mode
                 and then not User
               then
                  Result.Append
                    (F.New_Parameter
                       (Name (Parameter) & "_Last", F.New_Name ("Natural"),
                        Syn.Out_Mode));
               end if;
            end loop;
            return Result.To_Array;
         end Profile;

         ---------------------
         -- Received_Record --
         ---------------------

         function Received_Record
           (Info  : Types.Type_Info;
            Index : Types.Word_Position;
            Using : not null access function
                      (Decoded : not null Syn.Node_Access)
                       return not null Syn.Node_Access)
            return not null Syn.Node_Access
         is
            Received : constant not null Syn.Node_Access :=
              F.New_Name ("Received");
         begin
            Body_Context.Add ("System.Storage_Elements");
            return F.New_Block
              (Declarations =>
                 [F.New_Object
                    ("Received",
                     F.New_Call
                       ("System.Storage_Elements.Storage_Array",
                        [F.New_Binary
                           (F.New_Integer_Literal (1), "..",
                            F.New_Call
                              ("System.Storage_Elements.Storage_Count",
                               [Reply_Word (Index)]))]))],
               Statements   =>
                 [Call (System_Calls & "Copy_Received_Buffer",
                        [F.New_Attribute (Received, "Length"),
                         F.New_Attribute (Received, "Address")]),
                  Using
                    (F.New_Call
                       (To_String (Info.Unit) & ".Decode", [Received]))]);
         end Received_Record;

         ----------------
         -- Reply_Word --
         ----------------

         function Reply_Word
           (Index : Types.Word_Position)
            return not null Syn.Node_Access
         is
            Position : constant not null Syn.Node_Access :=
              Types.Position_Expression (F, Index);
         begin
            return F.New_Call
              ("Natural",
               [F.New_Call
                  (System_Calls & "Get_Word_32", [Params, Position])]);
         end Reply_Word;

         Parameters : constant Syn.Node_Array :=
           [Item_Parameter]
           & Profile
           & (if Returns_String and then not User
              then [F.New_Parameter
                      ("Result", F.New_Name ("String"), Syn.Out_Mode),
                    F.New_Parameter
                      ("Last", F.New_Name ("Natural"), Syn.Out_Mode)]
              else Syn.No_Nodes);

         Indicator     : constant Syn.Overriding_Kind :=
           (if User then Syn.Is_Overriding else Syn.No_Indicator);

         Specification : constant not null Syn.Node_Access :=
           (if Subprogram.Is_Function
              and then (User or else not Returns_String)
            then F.New_Function
                   (Subprogram_Name,
                    F.New_Name
                      (if User and then Result.Category = Interface_Value
                       then Types.Object_Class (Result)
                       else Client_Type_Of (Result)),
                    Parameters,
                    Indicator => Indicator)
            else F.New_Procedure
                   (Subprogram_Name, Parameters, Indicator => Indicator));

         Declarations : Node_List;
         Statements  : Node_List;
         Reply_Words : Types.Word_Position := Types.First_Word;
         Reply_Caps  : Natural := 0;
         Index       : Types.Word_Position := Types.First_Word;
         Cap_Index   : Natural := 0;
         Out_Array   : Syn.Node_Access := null;
         --  The out array just before the parameter being decoded, if
         --  there is one: an out offset after it is its Last (#93).

      begin
         Public_Part.Append (Specification);
         Components.Append
           (F.New_Component
              (Subprogram_Name, F.New_Name (Capability_Name),
               F.New_Name ("Rose.Capabilities.Null_Capability")));

         if User then
            Statements.Append (Load_If_Closed);
         end if;
         Statements.Append
           (Call (System_Calls & "Initialize_Send",
                  [Params, F.New_Name ("Item." & Subprogram_Name)]));
         if Packed then
            Statements.Append (Call (System_Calls & "Start_Items", [Params]));
         end if;

         for Parameter of Subprogram.Parameters loop
            declare
               Parameter_Info : constant Types.Type_Info := Info (Parameter);
               Value          : constant not null Syn.Node_Access :=
                 F.New_Name (Name (Parameter));
               Sent           : Syn.Node_Access := Value;
               --  What is sent: Value, or for a stream array, a storage
               --  array at its address (idle#77).
            begin
               if Types.Is_Stream_Array (Parameter_Info)
                 and then Parameter.Mode /= Idle.Syntax.Out_Mode
               then
                  Body_Context.Add ("System.Storage_Elements");
                  Declarations.Append
                    (F.New_Object
                       (Name (Parameter) & "_Storage",
                        F.New_Call
                          ("System.Storage_Elements.Storage_Array",
                           [F.New_Binary
                              (F.New_Integer_Literal (1), "..",
                               F.New_Attribute (Value, "Length"))]),
                        Aspects =>
                          [F.New_Aspect ("Import"),
                           F.New_Aspect
                             ("Address",
                              F.New_Attribute (Value, "Address"))]));
                  Sent := F.New_Name (Name (Parameter) & "_Storage");
               end if;

               if Parameter_Info.Category = Record_Value
                 and then Parameter.Mode /= Idle.Syntax.Out_Mode
               then
                  --  The record's encoding is sent (idle#113).
                  Body_Context.Add ("System.Storage_Elements");
                  Declarations.Append
                    (F.New_Object
                       (Name (Parameter) & "_Encoded",
                        F.New_Name ("System.Storage_Elements.Storage_Array"),
                        F.New_Call
                          (To_String (Parameter_Info.Unit) & ".Encode",
                           [Value]),
                        Is_Constant => True));
                  Sent := F.New_Name (Name (Parameter) & "_Encoded");
               end if;

               Use_Type
                 (Parameter_Info,
                  Is_Out  => Parameter.Mode = Idle.Syntax.Out_Mode,
                  Decoded => Parameter.Mode /= Idle.Syntax.In_Mode);

               if Packed and then Types.Is_Buffer (Parameter_Info) then
                  Statements.Append
                    (Call (System_Calls
                           & (if Parameter_Info.Category = String_Value
                              then "Send_Text_Item"
                              else "Send_Storage_Item"),
                           [Params, Sent]));
               elsif Parameter.Mode /= Idle.Syntax.Out_Mode then
                  case Parameter_Info.Category is
                     when Word_Value | Double_Word_Value =>
                        Statements.Append
                          (Types.Send
                             (F, Parameter_Info, "Params", Name (Parameter)));
                     when Capability_Value =>
                        Statements.Append
                          (Call (System_Calls & "Send_Cap", [Params, Value]));
                     when Interface_Value =>
                        Statements.Append
                          (Call (System_Calls & "Send_Cap",
                                 [Params,
                                  (if User
                                   then F.New_Name
                                          (Name (Parameter) & "."
                                           & Types.Cap_Function
                                               (Parameter_Info))
                                   else F.New_Call
                                          (Qualified
                                             (Client_Package (Parameter_Info),
                                              "Get_Interface_Cap"),
                                           [Value]))]));
                     when String_Value =>
                        Statements.Append
                          (Call (System_Calls & "Send_Text",
                                 [Params,
                                  (if User
                                     and then Parameter.Mode
                                              = Idle.Syntax.In_Out_Mode
                                   then F.New_Call
                                          ("Rose.Texts.To_String", [Value])
                                   else Value)]));
                        if Parameter.Mode = Idle.Syntax.In_Out_Mode then
                           --  The server writes the new text in place.
                           Statements.Append
                             (F.New_Assignment
                                (F.New_Call
                                   ("Params.Control.Flags",
                                    [F.New_Name
                                       ("Rose.Invocation.Writable_Buffer")]),
                                 F.New_Name ("True")));
                        end if;
                     when Record_Value =>
                        Statements.Append
                          (Call (System_Calls & "Send_Storage_Array",
                                 [Params, Sent, F.New_Name ("False")]));
                     when Storage_Value =>
                        Statements.Append
                          (Call (System_Calls & "Send_Storage_Array",
                                 [Params, Sent,
                                  F.New_Name
                                    (if Parameter.Mode = Idle.Syntax.In_Mode
                                     then "False" else "True")]));
                     when Unknown =>
                        raise Program_Error;
                  end case;
               elsif Parameter_Info.Category = Record_Value then
                  Statements.Append
                    (Call (System_Calls & "Receive_Buffer", [Params]));
               elsif User and then Parameter_Info.Category = String_Value then
                  Statements.Append
                    (Call (System_Calls & "Receive_Buffer",
                           [Params,
                            F.New_Name ("Rose.Texts.Max_Length")]));
               elsif Types.Is_Buffer (Parameter_Info) then
                  Statements.Append
                    (Call (System_Calls & "Receive_Buffer",
                           [Params, F.New_Attribute (Value, "Length")]));
               end if;

               if User
                 and then Parameter_Info.Category = String_Value
                 and then Parameter.Mode /= Idle.Syntax.In_Mode
               then
                  Spec_Context.Add ("Rose.Texts");
               end if;

               if Parameter.Mode /= Idle.Syntax.In_Mode then
                  Reply_Words :=
                    Types.Next (Reply_Words, Parameter_Info)
                    + (if Parameter_Info.Category
                            in String_Value | Record_Value
                       then 1 else 0);
                  if Parameter_Info.Category in
                    Capability_Value | Interface_Value
                  then
                     Reply_Caps := Reply_Caps + 1;
                  end if;
               end if;
            end;
         end loop;

         if Subprogram.Is_Function then
            Use_Type (Result, Is_Result => True, Decoded => True);
            Reply_Words :=
              (if Returns_String or else Returns_Record
               then Reply_Words + 1
               else Types.Next (Reply_Words, Result));
         end if;

         if Reply_Words /= Types.First_Word then
            Statements.Append
              (Call (System_Calls & "Receive_Words",
                     [Params,
                      Types.Position_Expression
                        (F, Reply_Words, As_Index => False)]));
         end if;
         if Subprogram.Is_Function
           and then Result.Category in Capability_Value | Interface_Value
         then
            Reply_Caps := Reply_Caps + 1;
         end if;
         if Reply_Caps > 0 then
            Statements.Append
              (Call (System_Calls & "Receive_Caps",
                     [Params,
                      F.New_Integer_Literal
                        (Long_Long_Long_Integer (Reply_Caps))]));
         end if;
         if Returns_String or else Returns_Record then
            Statements.Append
              (Call (System_Calls & "Receive_Buffer", [Params]));
         end if;

         --  A subprogram that the server doesn't have was bound as the
         --  null cap (Rose ADR 0075, section 3): it fails as a refused
         --  call would, with Invalid_Operation, and nothing is invoked.

         Declarations.Append
           (F.New_Use ("Rose.Capabilities.Capability", Use_Type => True));
         Statements.Append
           (F.New_If
              (Condition =>
                 F.New_Binary
                   (F.New_Name ("Item." & Subprogram_Name), "=",
                    F.New_Name ("Rose.Capabilities.Null_Capability")),
               Then_Part =>
                 [F.New_Assignment
                    (F.New_Call ("Params.Control.Flags",
                                 [F.New_Name ("Rose.Invocation.Error")]),
                     F.New_Name ("True")),
                  F.New_Assignment
                    (F.New_Name ("Params.Control.Error"),
                     F.New_Name ("Rose.Invocation.Invalid_Operation"))],
               Else_Part =>
                 [Call (System_Calls & "Invoke_Capability", [Params])]));
         if User then
            for Statement of Raise_On_Error (Subprogram_Name) loop
               Statements.Append (Statement);
            end loop;
         else
            Statements.Append
              (F.New_Assignment
                 (F.New_Name ("Last_Error"),
                  F.New_Name ("Rose.Invocation.OK")));
            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Call ("Params.Control.Flags",
                                [F.New_Name ("Rose.Invocation.Error")]),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("Last_Error"),
                        F.New_Name ("Params.Control.Error"))]));
         end if;

         for Parameter of Subprogram.Parameters loop
            if Parameter.Mode /= Idle.Syntax.In_Mode then
               declare
                  Parameter_Info : constant Types.Type_Info :=
                    Info (Parameter);
                  Value          : constant not null Syn.Node_Access :=
                    F.New_Name (Name (Parameter));
               begin
                  if Parameter_Info.Category = String_Value and then User then
                     --  The text is copied from the reply.
                     Statements.Append
                       (F.New_Block
                          (Declarations =>
                             [F.New_Object
                                ("Received",
                                 F.New_Call
                                   ("String",
                                    [F.New_Binary
                                       (F.New_Integer_Literal (1), "..",
                                        F.New_Name
                                          ("Rose.Texts.Max_Length"))])),
                              F.New_Object
                                ("Received_Last", F.New_Name ("Natural"))],
                           Statements   =>
                             [Call (System_Calls & "Copy_Text",
                                    [Params,
                                     Reply_Word (Index),
                                     F.New_Name ("Received"),
                                     F.New_Name ("Received_Last")]),
                              F.New_Assignment
                                (Value,
                                 F.New_Call
                                   ("Rose.Texts.To_Text",
                                    [F.New_Call
                                       ("Received",
                                        [F.New_Binary
                                           (F.New_Integer_Literal (1), "..",
                                            F.New_Name
                                              ("Received_Last"))])]))]));
                     Index := Index + 1;
                  elsif Parameter_Info.Category = Record_Value then
                     declare
                        function Assign
                          (Decoded : not null Syn.Node_Access)
                           return not null Syn.Node_Access
                        is (F.New_Assignment (Value, Decoded));
                     begin
                        Statements.Append
                          (Received_Record
                             (Parameter_Info, Index, Assign'Access));
                     end;
                     Index := Index + 1;
                  elsif Parameter_Info.Category = String_Value then
                     Statements.Append
                       (Call (System_Calls & "Copy_Text",
                              [Params,
                               Reply_Word (Index),
                               Value,
                               F.New_Name (Name (Parameter) & "_Last")]));
                     Index := Index + 1;
                  elsif Types.Is_Buffer (Parameter_Info) then
                     Statements.Append
                       (Call (System_Calls & "Copy_Received_Buffer",
                              [F.New_Attribute (Value, "Length"),
                               F.New_Attribute (Value, "Address")]));
                  elsif Parameter_Info.Category = Capability_Value then
                     Statements.Append
                       (F.New_Assignment
                          (Value,
                           Sent_Cap (F.New_Integer_Literal
                                 (Long_Long_Long_Integer (Cap_Index)))));
                     Cap_Index := Cap_Index + 1;
                  elsif Parameter_Info.Category = Interface_Value
                    and then User
                    and then Parameter.Mode = Idle.Syntax.In_Out_Mode
                  then
                     --  The object was passed by reference, and is still
                     --  the caller's: the cap that the server sends back
                     --  is not used.
                     Cap_Index := Cap_Index + 1;
                  elsif Parameter_Info.Category = Interface_Value then
                     Statements.Append
                       (Call (Qualified (Client_Package (Parameter_Info),
                                         "Open"),
                              [Value,
                               Sent_Cap (F.New_Integer_Literal
                                     (Long_Long_Long_Integer (Cap_Index)))]));
                     Cap_Index := Cap_Index + 1;
                  elsif Types.Is_Offset (Parameter_Info)
                    and then Out_Array /= null
                  then
                     --  The array's Last (#93). The server's array starts
                     --  at 1, so the word it sends is the count read;
                     --  Last indexes the caller's array, which may start
                     --  anywhere.
                     Declarations.Append
                       (F.New_Use
                          (To_String (Parameter_Info.Ada_Name),
                           Use_Type => True));
                     Statements.Append
                       (F.New_Assignment
                          (Value,
                           F.New_Binary
                             (F.New_Binary
                                (F.New_Attribute (Out_Array, "First"), "-",
                                 F.New_Integer_Literal (1)),
                              "+",
                              Types.Decode
                                (F, Parameter_Info, "Params", Index))));
                     Index := Types.Next (Index, Parameter_Info);
                  else
                     Statements.Append
                       (F.New_Assignment
                          (Value,
                           Types.Decode (F, Parameter_Info, "Params", Index)));
                     Index := Types.Next (Index, Parameter_Info);
                  end if;
               end;
            end if;

            Out_Array :=
              (if Parameter.Mode /= Idle.Syntax.In_Mode
                 and then Info (Parameter).Category = Storage_Value
               then F.New_Name (Name (Parameter))
               else null);
         end loop;

         if Subprogram.Is_Function then
            case Result.Category is
               when Word_Value | Double_Word_Value =>
                  Statements.Append
                    (F.New_Return (Types.Decode (F, Result, "Params", Index)));
               when Capability_Value =>
                  Statements.Append
                    (F.New_Return
                       (Sent_Cap (F.New_Integer_Literal
                              (Long_Long_Long_Integer (Cap_Index)))));
               when Interface_Value =>
                  Statements.Append
                    (if User
                     then F.New_Return
                            (F.New_Call
                               (Qualified (Client_Package (Result),
                                           "From_Cap"),
                                [Sent_Cap (F.New_Integer_Literal
                                       (Long_Long_Long_Integer
                                          (Cap_Index)))]))
                     else F.New_Block
                       (Declarations =>
                          [F.New_Object
                             ("Result",
                              F.New_Name (Client_Type_Of (Result)))],
                        Statements   =>
                          [Call (Qualified (Client_Package (Result), "Open"),
                                 [F.New_Name ("Result"),
                                  Sent_Cap (F.New_Integer_Literal
                                        (Long_Long_Long_Integer
                                           (Cap_Index)))]),
                           F.New_Return (F.New_Name ("Result"))]));
               when String_Value =>
                  if User then
                     --  A string of the length in the reply, copied from
                     --  it.
                     Statements.Append
                       (F.New_Block
                          (Declarations =>
                             [F.New_Object
                                ("Result",
                                 F.New_Call
                                   ("String",
                                    [F.New_Binary
                                       (F.New_Integer_Literal (1), "..",
                                        Reply_Word (Index))])),
                              F.New_Object ("Last", F.New_Name ("Natural"))],
                           Statements   =>
                             [Call (System_Calls & "Copy_Text",
                                    [Params,
                                     F.New_Attribute
                                       (F.New_Name ("Result"), "Length"),
                                     F.New_Name ("Result"),
                                     F.New_Name ("Last")]),
                              F.New_Return
                                (F.New_Call
                                   ("Result",
                                    [F.New_Binary
                                       (F.New_Integer_Literal (1), "..",
                                        F.New_Name ("Last"))]))]));
                  else
                     Statements.Append
                       (Call (System_Calls & "Copy_Text",
                              [Params, Reply_Word (Index),
                               F.New_Name ("Result"),
                               F.New_Name ("Last")]));
                  end if;
               when Record_Value =>
                  declare
                     function Return_It
                       (Decoded : not null Syn.Node_Access)
                        return not null Syn.Node_Access
                     is (F.New_Return (Decoded));
                  begin
                     Statements.Append
                       (Received_Record (Result, Index, Return_It'Access));
                  end;
               when Storage_Value | Unknown =>
                  raise Program_Error;
            end case;
         end if;

         Bodies.Add
           (Subprogram_Name,
            F.New_Subprogram_Body
              (Specification => Specification,
               Declarations  =>
                 [F.New_Object
                    ("Params", F.New_Name (Record_Name),
                     Is_Aliased => True)]
                 & Declarations.To_Array,
               Statements    => Statements.To_Array));
      end Add_Subprogram;

      --------------------
      -- Bind_Aggregate --
      --------------------

      function Bind_Aggregate return String is
         Result : Unbounded_String;
      begin
         for Subprogram of Subprograms loop
            Result :=
              Result
              & (if Result = Null_Unbounded_String
                 then ""
                 else "," & ASCII.LF & " ")
              & Endpoint_Name (Subprogram);
         end loop;
         return (if Natural (Subprograms.Length) = 1
                 then "(1 => " & To_String (Result) & ")"
                 else "(" & To_String (Result) & ")");
      end Bind_Aggregate;

      ----------
      -- Call --
      ----------

      function Call
        (Name      : String;
         Arguments : Syn.Node_Array := Syn.No_Nodes)
         return not null Syn.Node_Access
      is
      begin
         if Arguments'Length = 0 then
            return F.New_Call_Statement (F.New_Name (Name));
         else
            return F.New_Call_Statement (F.New_Call (Name, Arguments));
         end if;
      end Call;

      -----------------------
      -- Client_Components --
      -----------------------

      function Client_Components return Syn.Node_Array is
      begin
         return [F.New_Component
                   ("Is_Open", F.New_Name ("Boolean"), F.New_Name ("False")),
                 F.New_Component
                   ("Interface_Cap", F.New_Name (Capability_Name),
                    F.New_Name ("Rose.Capabilities.Null_Capability"))]
           & (if User
              then [for Ancestor of Ancestors =>
                      F.New_Component
                        (Ancestor_Cap (Ancestor),
                         F.New_Name (Capability_Name),
                         F.New_Name ("Rose.Capabilities.Null_Capability"))]
              else Syn.No_Nodes)
           & Components.To_Array;
      end Client_Components;

      --------------------
      -- Client_Package --
      --------------------

      function Client_Package (Info : Types.Type_Info) return String is
      begin
         if Idle.Names.Key (To_String (Info.Interface_Name))
           = Idle.Names.Key (Ada_Name)
         then
            return "";
         else
            return To_String (Info.Unit);
         end if;
      end Client_Package;

      ----------------------
      -- Client_Parameter --
      ----------------------

      function Client_Parameter
        (Mode : Syn.Parameter_Mode := Syn.In_Mode)
         return not null Syn.Node_Access
      is
      begin
         return F.New_Parameter
           ((if Mode in Syn.In_Mode then "Item" else "Client"),
            F.New_Name (Client_Type), Mode);
      end Client_Parameter;

      --------------------
      -- Client_Type_Of --
      --------------------

      function Client_Type_Of (Info : Types.Type_Info) return String is
      begin
         if Info.Category in Types.Interface_Value
           and then Client_Package (Info) = ""
         then
            return Client_Type;
         else
            return To_String (Info.Ada_Name);
         end if;
      end Client_Type_Of;

      --------------------
      -- Item_Parameter --
      --------------------

      function Item_Parameter return not null Syn.Node_Access is
      begin
         if User then
            --  For functions too: the client gets its caps on its first
            --  call.
            return F.New_Parameter
              ("Item", F.New_Name (Client_Type), Syn.In_Out_Mode);
         else
            return Client_Parameter;
         end if;
      end Item_Parameter;

      -----------------------
      -- Load_Declarations --
      -----------------------

      function Load_Declarations return Syn.Node_Array is
      begin
         if Subprograms.Is_Empty then
            return Syn.No_Nodes;
         end if;
         return
           [F.New_Object
              ("Params", F.New_Name (Record_Name), Is_Aliased => True),
            F.New_Object
              ("Caps",
               F.New_Call
                 ("Rose.Capabilities.Capability_Array",
                  [F.New_Binary
                     (F.New_Integer_Literal (1), "..",
                      F.New_Name (Count_Name))]),
               (if User then null
                else F.New_Raw
                       ("(others => Rose.Capabilities.Null_Capability)"))),
            --  The caps of the subprograms, in the order of their index
            --  constants, from 1. For the kernel target, null until
            --  received, so that a failed open leaves no stale cap in the
            --  client (#184); the user target raises instead.
            F.New_Object
              ("Index", F.New_Name ("Natural"), F.New_Integer_Literal (0)),
            --  The index of the subprogram whose cap is next.
            F.New_Object
              ("First", F.New_Name ("Natural"), F.New_Name ("Natural'Last")),
            --  The index of the subprogram whose cap is Params.Caps (0),
            --  or Natural'Last before the first page.
            F.New_Object
              ("Bind_Ids",
               F.New_Name (System_Calls & "Endpoint_Id_Array"),
               F.New_Raw (Bind_Aggregate),
               Is_Constant => True),
            --  The endpoint ids of the subprograms, in the same order as
            --  Caps, which Load_Statements binds (rose#2022).
            F.New_Object
              ("Bind_Error", F.New_Name ("Rose.Invocation.Invocation_Error"))];
      end Load_Declarations;

      ---------------------
      -- Load_Statements --
      ---------------------

      function Load_Statements
        (Interface_Cap : String;
         Client        : String)
         return Syn.Node_Array
      is
         Max_Bind_Ids : constant := 4;
         --  Rose.Invocation.Max_Bind_Ids: the ids that one bind names.

         function Image (Value : Positive) return String;
         --  Value without the leading space of Positive'Image.

         function Slice (First, Last : Positive) return String
         is (" (" & Image (First) & " .. " & Image (Last) & ")");

         function Image (Value : Positive) return String is
            Text : constant String := Positive'Image (Value);
         begin
            return Text (Text'First + 1 .. Text'Last);
         end Image;

         Params : constant not null Syn.Node_Access := F.New_Name ("Params");
         Index  : constant not null Syn.Node_Access := F.New_Name ("Index");
         First  : constant not null Syn.Node_Access := F.New_Name ("First");
         Max    : constant not null Syn.Node_Access :=
           F.New_Name ("Rose.Invocation.Max_Capabilities");
         Count  : constant not null Syn.Node_Access :=
           F.New_Call
             ("Natural'Min",
              [Max, F.New_Binary (F.New_Name (Count_Name), "-", First)]);
         --  The number of caps in the page that starts at First.

         --  The next page starts at Index, if Index is not in this one.
         Get_Page : constant Syn.Node_Array :=
           [F.New_Assignment (First, Index),
            Call (System_Calls & "Initialize_Send",
                  [Params, F.New_Name (Interface_Cap)]),
            Call (System_Calls & "Send_Word",
                  [Params,
                   F.New_Call ("Natural", [F.New_Integer_Literal (0)])]),
            Call (System_Calls & "Send_Word", [Params, First]),
            Call (System_Calls & "Send_Word", [Params, Count]),
            Call (System_Calls & "Receive_Caps", [Params, Count]),
            Call (System_Calls & "Invoke_Capability", [Params])]
           & (if User then Raise_On_Error ("Open") else Syn.No_Nodes);
         --  The kernel target notes a refusal, and then asks for no more
         --  pages, and reads no caps from a reply that has none: they stay
         --  null (#184).
         function No_Error return not null Syn.Node_Access
         is (F.New_Binary
               (F.New_Name ("Last_Error"), "=",
                F.New_Name ("Rose.Invocation.OK")));
         Page_Refused : constant Syn.Node_Array :=
           (if User then Syn.No_Nodes
            else
              [F.New_If
                 (Condition =>
                    F.New_Call ("Params.Control.Flags",
                                [F.New_Name ("Rose.Invocation.Error")]),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("Last_Error"),
                        F.New_Name ("Params.Control.Error"))])]);
         Page_Wanted : constant not null Syn.Node_Access :=
           F.New_Binary
             (F.New_Binary (First, ">", Index),
              "or else",
              F.New_Binary
                (F.New_Binary (Index, "-", First), ">=", Max));
         Take_Cap : constant not null Syn.Node_Access :=
           F.New_Assignment
             (F.New_Name ("Cap"),
              Sent_Cap (F.New_Call
                    ("Rose.Invocation.Capability_Index",
                     [F.New_Binary (Index, "-", First)])));
         Positional : constant Syn.Node_Array :=
           [F.New_For_Of_Loop
              ("Cap", F.New_Name ("Caps"),
               [F.New_If
                  (Condition =>
                     (if User then Page_Wanted
                      else F.New_Binary (No_Error, "and then", Page_Wanted)),
                   Then_Part => Get_Page & Page_Refused),
                (if User then Take_Cap
                 else F.New_If (Condition => No_Error,
                                Then_Part => [Take_Cap])),
                F.New_Assignment
                  (Index,
                   F.New_Binary (Index, "+", F.New_Integer_Literal (1)))])];
         --  The request by position, for a server that declared no
         --  members.

         Bind_Count : constant Natural := Natural (Subprograms.Length);
         Binds      : Node_List;
         Error      : constant String := "Bind_Error";

         function Bind (First, Last : Positive)
           return not null Syn.Node_Access
         is (Call (System_Calls & "Bind",
                   [F.New_Name (Interface_Cap),
                    F.New_Name ("Bind_Ids" & Slice (First, Last)),
                    F.New_Name ("Caps" & Slice (First, Last)),
                    F.New_Name (Error)]));

         function Is_Error (Value : String) return not null Syn.Node_Access
         is (F.New_Binary
               (F.New_Name (Error), "=",
                F.New_Name ("Rose.Invocation." & Value)));

      begin
         if Subprograms.Is_Empty then
            return Syn.No_Nodes;
         end if;

         --  Bind the subprograms' caps by endpoint id, four to a call
         --  (Rose ADR 0075, section 3). The kernel answers, and the server
         --  isn't called. A server that declared no members makes the
         --  first call fail with Invalid_Operation, and then the caps are
         --  asked for by position.

         Tests_Error := True;
         for First in 1 .. Bind_Count loop
            if (First - 1) mod Max_Bind_Ids = 0 then
               declare
                  Last : constant Positive :=
                    Natural'Min (Bind_Count, First + Max_Bind_Ids - 1);
               begin
                  if First = 1 then
                     Binds.Append (Bind (First, Last));
                  else
                     Binds.Append
                       (F.New_If
                          (Condition => Is_Error ("OK"),
                           Then_Part => [Bind (First, Last)]));
                  end if;
               end;
            end if;
         end loop;

         if User then
            Binds.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Binary
                         (F.New_Name (Error), "/=",
                          F.New_Name ("Rose.Invocation.OK")),
                       "and then",
                       F.New_Binary
                         (F.New_Name (Error), "/=",
                          F.New_Name ("Rose.Invocation.Invalid_Operation"))),
                  Then_Part =>
                    [F.New_Raise
                       (F.New_Name
                          ("Rose.Interfaces.Objects.Invocation_Error"),
                        F.New_String_Literal (Ada_Name & ".Open"))]));
         else
            --  A refused bind leaves the caps null, and the client closed
            --  (#184).
            Binds.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Binary
                         (F.New_Name (Error), "/=",
                          F.New_Name ("Rose.Invocation.OK")),
                       "and then",
                       F.New_Binary
                         (F.New_Name (Error), "/=",
                          F.New_Name ("Rose.Invocation.Invalid_Operation"))),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("Last_Error"), F.New_Name (Error))]));
         end if;

         return
           Binds.To_Array
           & [F.New_If
                (Condition => Is_Error ("Invalid_Operation"),
                 Then_Part => Positional)]
           & [for Subprogram of Subprograms =>
                F.New_Assignment
                  (F.New_Name (Client & "." & Name (Subprogram)),
                   F.New_Call
                     ("Caps",
                      [F.New_Binary
                         (F.New_Name (Index_Name (Subprogram)), "+",
                          F.New_Integer_Literal (1))]))];
      end Load_Statements;

      --------------------
      -- Raise_On_Error --
      --------------------

      function Raise_On_Error (What : String) return Syn.Node_Array is
         Message : constant String := Ada_Name & "." & What;

         function Failed return not null Syn.Node_Access
         is (F.New_Call ("Params.Control.Flags",
                         [F.New_Name ("Rose.Invocation.Error")]));
         --  A new node each time, as each is in one place in the tree.

      begin
         Tests_Error := True;
         Raises_Failure := True;
         return
           [F.New_If
              (Condition =>
                 F.New_Binary
                   (Failed, "and then",
                    F.New_Binary
                      (F.New_Name ("Params.Control.Error"), "=",
                       F.New_Name ("Rose.Invocation.Interrupted"))),
               Then_Part =>
                 [F.New_Raise
                    (F.New_Name ("Rose.Interfaces.Objects.Interrupted"),
                     F.New_String_Literal (Message))]),
            F.New_If
              (Condition => Failed,
               Then_Part =>
                 [F.New_Raise
                    (F.New_Name ("Rose.Interfaces.Objects.Invocation_Error"),
                     F.New_Call
                       (System_Calls & "Reasons.Failure_Message",
                        [F.New_String_Literal (Message),
                         F.New_Name ("Params")]))])];
      end Raise_On_Error;

      --------------
      -- Use_Type --
      --------------

      procedure Use_Type
        (Info      : Types.Type_Info;
         Is_Out    : Boolean := False;
         Is_Result : Boolean := False;
         Decoded   : Boolean := False)
      is
         Unit : constant String := To_String (Info.Unit);
      begin
         if User and then Info.Category in Types.Interface_Value then
            if Unit /= Package_Name then
               if Is_Out then
                  Spec_Context.Add_Limited (Unit);
               end if;
               if Is_Out or else Is_Result then
                  Body_Context.Add (Unit);
               end if;
            end if;
            if not Is_Out
              and then Types.Object_Unit (Info)
                         /= "Rose.Interfaces." & Ada_Name
            then
               Spec_Context.Add (Types.Object_Unit (Info));
            end if;
         elsif Unit /= ""
           and then Unit /= "Rose.Interfaces." & Ada_Name
           and then Unit /= Package_Name
         then
            Spec_Context.Add (Unit);
         end if;
         if Types.Uses_Words_Unit
              (Info, Decoded, Sent => not Is_Out and then not Is_Result)
         then
            Uses_Words := True;
         end if;
         if Types.Compares_Words (Info, Decoded) then
            Tests_Zero := True;
         end if;
      end Use_Type;

      -----------------------
      -- Write_Conversions --
      -----------------------

      --  A client of each ancestor, which can call only the ancestor's
      --  subprograms. If the client has an interface cap, the server is
      --  asked for the interface cap of the ancestor (the word sent is
      --  its position in Idle.Hierarchy.Ancestors), and the result is
      --  opened from it, so it can be sent to another process. A
      --  writable directory is passed as a read-only one this way.
      --  Otherwise the result is opened from the caps of the ancestor's
      --  subprograms, and has no interface cap. Neither can be used to
      --  get this interface's caps back.
      --
      --  The conversions are a child of the client, written only for an
      --  interface with ancestors, so that only a program that converts
      --  depends on the ancestors' clients.

      procedure Write_Conversions is
         Ancestors           : constant Idle.Hierarchy.Interface_Vectors.Vector
           := Idle.Hierarchy.Ancestors (Item);
         Conversions_Context : Context_List;
         Conversions_Body    : Context_List;
         Conversions_Part    : Node_List;
         Conversions_Bodies  : Body_List;
         Index               : Natural := 0;
      begin
         if Ancestors.Is_Empty then
            return;
         end if;

         for Ancestor of Ancestors loop
            Index := Index + 1;
            declare
               Ancestor_Name : constant String :=
                 Idle.Names.Simple_Name (To_String (Ancestor.Name));
               Ancestor_Package : constant String :=
                 "Rose.Interfaces."
                 & Idle.Names.Ada_Name (To_String (Ancestor.Name))
                 & ".Client";
               Ancestor_Type : constant String :=
                 Ancestor_Package & "." & Ancestor_Name & "_Client";
               Specification : constant not null Syn.Node_Access :=
                 F.New_Function
                   ("To_" & Ancestor_Name, F.New_Name (Ancestor_Type),
                    [Client_Parameter]);
               Params : constant not null Syn.Node_Access :=
                 F.New_Name ("Params");
            begin
               Conversions_Context.Add (Ancestor_Package);
               Conversions_Part.Append (Specification);
               Conversions_Bodies.Add
                 ("To_" & Ancestor_Name,
                  F.New_Subprogram_Body
                    (Specification => Specification,
                     Declarations  =>
                       [F.New_Use
                          ("Rose.Capabilities.Capability", Use_Type => True),
                        F.New_Object
                          ("Params", F.New_Name (Record_Name),
                           Is_Aliased => True),
                        F.New_Object
                          ("Result", F.New_Name (Ancestor_Type))],
                     Statements    =>
                       [F.New_If
                          (Condition =>
                             F.New_Binary
                               (F.New_Name ("Item.Interface_Cap"), "=",
                                F.New_Name
                                  ("Rose.Capabilities.Null_Capability")),
                           Then_Part =>
                             [Call
                                (Ancestor_Package & ".Open_Cap_Set",
                                 [F.New_Name ("Result")]
                                 & [for Subprogram of Support.Subprograms
                                                        (Ancestor) =>
                                      F.New_Name
                                        ("Item." & Name (Subprogram))])],
                           Else_Part =>
                             [Call (System_Calls & "Initialize_Send",
                                    [Params,
                                     F.New_Name ("Item.Interface_Cap")]),
                              Call (System_Calls & "Send_Word",
                                    [Params,
                                     F.New_Call
                                       ("Natural",
                                        [F.New_Integer_Literal
                                           (Long_Long_Long_Integer
                                              (Index))])]),
                              Call (System_Calls & "Receive_Caps",
                                    [Params, F.New_Integer_Literal (1)]),
                              Call (System_Calls & "Invoke_Capability",
                                    [Params]),
                              Call (Ancestor_Package & ".Open",
                                    [F.New_Name ("Result"),
                                     Sent_Cap (F.New_Integer_Literal (0))])]),
                        F.New_Return (F.New_Name ("Result"))]));
            end;
         end loop;

         Conversions_Body.Add ("Rose.Invocation");
         Conversions_Body.Add ("Rose.System_Calls");

         Syn.Units.Write
           (F.New_Compilation_Unit
              (Context => Conversions_Context.To_Array (F),
               Item    =>
                 F.New_Package
                   (Name        => Package_Name & ".Conversions",
                    Public_Part => Conversions_Part.To_Array)),
            Output_Directory);

         Syn.Units.Write
           (F.New_Compilation_Unit
              (Context => Conversions_Body.To_Array (F),
               Item    =>
                 F.New_Package_Body
                   (Name         => Package_Name & ".Conversions",
                    Declarations => Conversions_Bodies.To_Array)),
            Output_Directory);
      end Write_Conversions;

   begin
      if User then
         Public_Part.Append
           (F.New_Private_Extension
              (Client_Type, F.New_Name (Object_Type (To_String (Item.Name))),
               Is_Limited => True));
      else
         Public_Part.Append (F.New_Private_Type (Client_Type));
      end if;
      Spec_Context.Add ("Rose.Capabilities");

      Add_Open_Cap_Set;
      Add_Open;
      if User then
         Add_From_Cap;
         Add_Load;
      end if;
      Add_Close ("Close", Release_First => Resource);
      if Resource then
         Add_Close ("Forget", Release_First => False);
      end if;
      for Member of Idle.Hierarchy.Members (Item) loop
         Add_Subprogram (Member);
      end loop;
      if User then
         Add_Cap_Functions;
      end if;
      Add_Getters;
      if not User then
         Add_Error_Functions;
      end if;

      Body_Context.Add ("Rose.System_Calls");
      if User then
         Body_Context.Add ("Rose.Interfaces.Objects");
         Body_Context.Add ("Rose.Invocation");
         if Raises_Failure then
            Body_Context.Add ("Rose.System_Calls.Reasons");
         end if;
      end if;
      if Uses_Words and then not Spec_Context.Contains ("Rose.Words") then
         Body_Context.Add ("Rose.Words");
      end if;

      --  A unit that the spec names, such as System.Storage_Elements for a
      --  Storage_Count result, is visible in the body already, and naming
      --  it again there is redundant, which -gnatwr rejects. The body adds
      --  it for a Stream_Element_Array argument (rose#1157).

      Body_Context.Exclude (Spec_Context);

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Spec_Context.To_Array (F),
            Item    =>
              F.New_Package
                (Name         => Package_Name,
                 Public_Part  => Public_Part.To_Array,
                 Private_Part =>
                   [(if User
                     then F.New_Record_Extension
                            (Client_Type,
                             F.New_Name (Object_Type (To_String (Item.Name))),
                             Components => Client_Components,
                             Is_Limited => True)
                     else F.New_Record_Type
                            (Client_Type, Client_Components))])),
         Output_Directory);

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Body_Context.To_Array (F),
            Item    =>
              F.New_Package_Body
                (Name         => Package_Name,
                 Declarations =>
                   (if Tests_Zero
                    then [F.New_Use ("Rose.Words.Word_32", Use_Type => True)]
                    else Syn.No_Nodes)
                   & (if User
                    then (if Tests_Error
                          then [F.New_Use
                                  ("Rose.Invocation.Invocation_Error",
                                   Use_Type => True)]
                          else Syn.No_Nodes)
                         & Body_Specs.To_Array
                    else [F.New_Use ("Rose.Invocation.Invocation_Error",
                                     Use_Type => True),
                          F.New_Object
                            ("Last_Error",
                             F.New_Name ("Rose.Invocation.Invocation_Error"),
                             F.New_Name ("Rose.Invocation.OK"))])
                   & Bodies.To_Array)),
         Output_Directory);

      if not User then
         Write_Conversions;
      end if;
   end Generate;

end Idle.Targets.Kernel.Client;
