with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;

with Syn;
with Syn.Factory;
with Syn.Units;

with Idle.Endpoints;
with Idle.Hierarchy;
with Idle.Names;
with Idle.Targets.Kernel.Support;
with Idle.Targets.Kernel.Types;

package body Idle.Targets.Kernel.Server is

   use Ada.Strings.Unbounded;
   use type Idle.Hierarchy.Interface_Vectors.Vector;
   use type Idle.Syntax.Parameter_Mode;
   use Idle.Targets.Kernel.Support;
   use type Syn.Node_Access;
   use type Syn.Node_Array;

   System_Calls : constant String := "Rose.System_Calls.";
   Server       : constant String := "Rose.Server.";

   --------------
   -- Generate --
   --------------

   procedure Generate
     (Item             : Idle.Syntax.Interface_Declaration;
      Output_Directory : String;
      Target           : Idle.Targets.Target)
   is
      User           : constant Boolean := Target = User_Target;
      --  The user target, whose server dispatches each call to an object
      --  that the program attached, instead of to a handler.
      Ada_Name       : constant String :=
        Idle.Names.Ada_Name (To_String (Item.Name));
      Package_Name   : constant String :=
        "Rose.Interfaces." & Ada_Name & ".Server";
      Interface_Id   : constant String := Interface_Name (Item);
      Subprograms    : constant Idle.Syntax.Subprogram_Vectors.Vector :=
        Support.Subprograms (Item);
      Interfaces     : constant Idle.Hierarchy.Interface_Vectors.Vector :=
        Idle.Hierarchy.Ancestors (Item) & Item;
      --  The server handles the interface id of each ancestor as well as
      --  its own.

      F              : Syn.Factory.Factory;
      Spec_Context   : Context_List;
      Body_Context   : Context_List;
      Compares_Words : Boolean := False;
      --  True if the body compares a data word with zero.
      Uses_Words     : Boolean := False;
      --  True if the body converts values to Rose.Words types.
      Has_Handlers   : Boolean := False;
      --  For the user target, True if the body has a handler that sends an
      --  exception's message as the reason of an error reply.
      Public_Part    : Node_List;
      Objects        : Node_List;
      Result_Types   : Context_List;
      --  For the user target, the interfaces of the results that have a
      --  subtype for their class-wide object type (see Result_Subtype).
      Handler_Specs  : Node_List;
      Bodies         : Body_List;

      function Sent_Cap
        (Index : not null Syn.Node_Access)
         return not null Syn.Node_Access
      is (F.New_Call
            ("Rose.Invocation.Sent_Cap",
             [F.New_Name ("Parameters"), Index]));
      --  Parameters.Caps (Index), or the null cap if it wasn't
      --  sent, so that a missing cap is null rather than whatever
      --  was in the slot (rose#892).

      function Call
        (Name      : String;
         Arguments : Syn.Node_Array := Syn.No_Nodes)
         return not null Syn.Node_Access;
      --  A procedure call statement.

      function Cap_Object (Subprogram : Idle.Syntax.Subprogram) return String
      is (Name (Subprogram) & "_Cap");
      --  The object that holds the cap of the endpoint of Subprogram, if
      --  the server is not instanced.

      function Get_Interface
        (For_Interface : Idle.Syntax.Interface_Declaration)
         return String
      is ("Handle_Get_"
          & Idle.Names.Simple_Name (To_String (For_Interface.Name))
          & "_Interface");

      function Id (For_Interface : Idle.Syntax.Interface_Declaration)
        return String
      is (if User
          then "Rose.Interfaces." & Ada_Name & "."
               & Interface_Name (For_Interface)
          else Interface_Name (For_Interface));
      --  The interface id of For_Interface. The user target's server
      --  package declares a type with the name of the interface id of
      --  Item, so it names the ids by their package.

      Interface_Type : constant String :=
        Idle.Names.Simple_Name (Ada_Name) & "_Interface";
      Resource       : constant Boolean := Is_Resource (Item);
      --  True if Item's objects are released (Rose ADR 0010).
      --  For the user target, the interface that a served object
      --  implements.
      --  The procedure that replies to an invocation of the interface id
      --  of For_Interface.

      Instance_Name  : constant String :=
        (if User then "Table.Server_Instance" else "Server_Instance");
      --  The caps of an instanced server. The user target keeps them in
      --  the table of the context, with the objects (idle#108); the
      --  kernel target in the package.

      Context_Parameter_Name : constant String := "Server_Context";
      --  For the user target, the context that a handler, and each
      --  subprogram that finds an object, is given (idle#108).

      function Handle (Subprogram : Idle.Syntax.Subprogram) return String
      is ("Handle_" & Name (Subprogram));
      --  The procedure that decodes an invocation of Subprogram.

      function Handler_Type (Subprogram : Idle.Syntax.Subprogram)
        return String
      is (Name (Subprogram) & "_Handler");
      --  The access type of the server's handler for Subprogram.

      function Local (Subprogram : Idle.Syntax.Subprogram) return String
      is ("Local_" & Name (Subprogram));
      --  The object that holds the server's handler for Subprogram.

      procedure Add_Attach;
      procedure Add_Attached_Objects;
      procedure Add_Release_Support;
      procedure Add_Get_Interface
        (For_Interface : Idle.Syntax.Interface_Declaration);
      procedure Add_Getters;
      procedure Add_Handler (Member : Idle.Hierarchy.Member);
      procedure Add_Handler_Type (Member : Idle.Hierarchy.Member);
      procedure Add_Owns;
      procedure Add_Publish;
      procedure Add_Remove_Instance;

      function Server_Type_Of (Info : Types.Type_Info) return String
      is (if Info.Category in Types.Interface_Value
          then Capability_Name
          else To_String (Info.Ada_Name));
      --  The Ada type of Info in the server, where an interface is a cap.

      function Uses_Text (Member : Idle.Hierarchy.Member) return Boolean
      is ((Member.Subprogram.Is_Function
           and then Types.Resolve
                      (Member.Owner, Member.Subprogram.Result, User)
                      .Category in Types.String_Value)
          or else
            (for some Parameter of Member.Subprogram.Parameters =>
               Types.Resolve (Member.Owner, Parameter.Of_Type, User).Category
                 in Types.String_Value
               and then Parameter.Mode not in Idle.Syntax.In_Mode));
      --  For the user target: True if the handler of Member copies a
      --  string or text to the buffer with Rose.Texts.Copy.

      function Result_Subtype (Info : Types.Type_Info) return String;
      --  For the user target: a subtype, declared in the body, for the
      --  class-wide object type of the interface result Info, whose name
      --  can be too long for a line with the local that holds it.

      procedure Use_Type
        (Info      : Types.Type_Info;
         Is_Result : Boolean := False;
         Decoded   : Boolean := False;
         Sent      : Boolean := True);
      --  Add what the server needs to name values of type Info, or the
      --  function result if Is_Result. Decoded is True for a value that
      --  the server reads from the request: an in or in out parameter.
      --  Sent is True for a value that the server puts in the reply: a
      --  result, or an out or in out parameter (rose#1155).
      --  For the user target, an interface
      --  argument is a client of the interface, and an interface result
      --  is an object of it.

      function Handler_Parameters return Syn.Node_Array;
      --  A parameter for the handler of each subprogram.

      function Handler_Spec_Parameters return Syn.Node_Array
      is ((if User
           then [F.New_Parameter
                   (Context_Parameter_Name,
                    F.New_Name ("Rose.Server.Server_Context"),
                    Syn.In_Out_Mode)]
           else Syn.No_Nodes)
          & [F.New_Parameter
               ("Parameters", F.New_Name (Record_Name), Syn.In_Out_Mode)]);
      --  The parameters of a procedure that handles an invocation. For
      --  the user target, it is a Rose.Server.Context_Handler, given the
      --  context that received the call (idle#108).

      function Keep_Handlers return Syn.Node_Array;
      --  Statements that save each handler in its Local object.

      function Register (Endpoint, Handler : String)
        return not null Syn.Node_Access;
      --  Register Handler for invocations of Endpoint.

      function Registrations return Syn.Node_Array;
      --  Register the handler of each interface id, and of each
      --  subprogram.

      function Member_Declarations return Syn.Node_Array;
      --  Declare the members of each interface that the server handles,
      --  so that its clients can bind them by endpoint id (Rose ADR 0075,
      --  section 2, rose#2022), once every endpoint is registered.

      ----------------
      -- Add_Attach --
      ----------------

      --  Create_Server and Attach_Interface do the same: register the
      --  handlers and, unless the server is instanced, create a single
      --  endpoint for each subprogram, and an anonymous endpoint for each
      --  interface id. An instanced server creates an endpoint for each
      --  identifier when it is first asked for the interface (see
      --  Add_Get_Interface).

      procedure Add_Attach is

         function Parameters return Syn.Node_Array
         is ([F.New_Parameter
                ("Server_Context",
                 F.New_Name ("Rose.Server.Server_Context"),
                 Syn.In_Out_Mode)]
             & Handler_Parameters
             & [F.New_Parameter
                  ("Instanced", F.New_Name ("Boolean"),
                   Default => F.New_Name ("False"))]);

         Create_Server : constant not null Syn.Node_Access :=
           F.New_Procedure ("Create_Server", Parameters);
         Attach        : constant not null Syn.Node_Access :=
           F.New_Procedure ("Attach_Interface", Parameters);

      begin
         Public_Part.Append (Create_Server);
         Public_Part.Append (Attach);

         Bodies.Add
           ("Attach_Interface",
            F.New_Subprogram_Body
              (Specification => Attach,
               Statements    =>
                 Keep_Handlers
                 & [for For_Interface of Interfaces =>
                      Register (Id (For_Interface),
                                Get_Interface (For_Interface))]
                 & [F.New_If
                      (Condition =>
                         F.New_Unary ("not", F.New_Name ("Instanced")),
                       Then_Part =>
                         [for Subprogram of Subprograms =>
                            F.New_Assignment
                              (F.New_Name (Cap_Object (Subprogram)),
                               F.New_Call
                                 (Server & "Create_Endpoint",
                                  [F.New_Name (Endpoint_Name (Subprogram))]))]
                         & [for For_Interface of Interfaces =>
                              Call (Server & "Create_Anonymous_Endpoint",
                                    [F.New_Name
                                       (Interface_Name (For_Interface))])])]
                 & [for Subprogram of Subprograms =>
                      Register (Endpoint_Name (Subprogram),
                                Handle (Subprogram))]
                 & Member_Declarations));

         Bodies.Add
           ("Create_Server",
            F.New_Subprogram_Body
              (Specification => Create_Server,
               Statements    =>
                 [Call ("Attach_Interface",
                        [F.New_Name ("Server_Context")]
                        & [for Subprogram of Subprograms =>
                             F.New_Name (Name (Subprogram))]
                        & [F.New_Name ("Instanced")])]));
      end Add_Attach;

      --------------------------
      -- Add_Attached_Objects --
      --------------------------

      --  For the user target: the interface of a served object, and a
      --  table of the objects attached to each context (idle#108). The
      --  table extends Rose.Server.Interface_Table, and the context keeps
      --  it under the interface id, so that each context serves only its
      --  own objects. It holds a vector of the objects, which grows with
      --  them (idle#83), and maps from each object's address and from its
      --  identifier to its slot. Each object has an identifier from
      --  Rose.Server.New_Identifier, unique in the process, so that the
      --  packages of interfaces with a common ancestor can share its
      --  endpoints: each handler serves the identifiers that Owns finds
      --  (idle#84). Identifier 0, which is that of a cap that is not
      --  instanced and of a restore notice, names the object in the first
      --  slot. Each object has an interface cap for its identifier.

      procedure Add_Attached_Objects is
         Object_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter
             ("Object", F.New_Name ("not null access " & Interface_Type
                                    & "'Class"));
         Context_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter
             (Context_Parameter_Name,
              F.New_Name ("Rose.Server.Server_Context"),
              Syn.In_Out_Mode);
         Lookup_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter
             (Context_Parameter_Name,
              F.New_Name ("Rose.Server.Server_Context"));
         --  The context whose objects a lookup searches. The table is
         --  changed through its access value, so the context is only read.
         Identifier_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter
             ("Identifier",
              F.New_Name ("Rose.Objects.Capability_Identifier"));
         Context_Name : constant not null Syn.Node_Access :=
           F.New_Name (Context_Parameter_Name);
         Attach : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Attach",
              [Context_Parameter, Object_Parameter,
               F.New_Parameter
                 ("Identifier",
                  F.New_Name ("Rose.Objects.Capability_Identifier"),
                  Default => F.New_Integer_Literal (0))]);
         --  Identifier 0 gives the object a new identifier. A new version
         --  of a replaceable server gives each object the identifier it
         --  had in the old version, which clients' caps name (Rose ADR
         --  0032).
         Publish : constant not null Syn.Node_Access :=
           F.New_Procedure ("Publish", [Context_Parameter, Object_Parameter]);
         Interface_Cap : constant not null Syn.Node_Access :=
           F.New_Function
             ("Interface_Cap", F.New_Name (Capability_Name),
              [Lookup_Parameter, Object_Parameter]);
         Identifier_Of : constant not null Syn.Node_Access :=
           F.New_Function
             ("Identifier_Of",
              F.New_Name ("Rose.Objects.Capability_Identifier"),
              [Lookup_Parameter, Object_Parameter]);
         --  The identifier of an attached object, or 0, which a
         --  replaceable server saves in its state.
         Table_Of : constant not null Syn.Node_Access :=
           F.New_Function
             ("Table_Of", F.New_Name ("Table_Access"), [Lookup_Parameter]);
         --  The context's table, or null if nothing is attached to it.
         Find : constant not null Syn.Node_Access :=
           F.New_Function
             ("Find", F.New_Name ("Object_Access"),
              [Lookup_Parameter, Identifier_Parameter]);
         Owns : constant not null Syn.Node_Access :=
           F.New_Function
             ("Owns", F.New_Name ("Boolean"),
              [Lookup_Parameter, Identifier_Parameter]);
         Count : constant not null Syn.Node_Access :=
           F.New_Call ("Natural", [F.New_Name ("Table.Attached.Length")]);
         Cap_Of : constant not null Syn.Node_Access :=
           F.New_Function
             ("Cap_Of", F.New_Name (Capability_Name),
              [Lookup_Parameter,
               F.New_Parameter
                 ("Object", F.New_Name (Interface_Type & "'Class")),
               F.New_Parameter
                 ("Interface_Id", F.New_Name ("Rose.Objects.Endpoint_Id"),
                  Default => F.New_Name (Id (Item)))]);
         Ancestors : constant Idle.Hierarchy.Interface_Vectors.Vector :=
           Idle.Hierarchy.Ancestors (Item);

         function Is_Ancestor (Last : Positive)
           return not null Syn.Node_Access
         is (if Last = 1
             then F.New_Binary
                    (F.New_Name ("Interface_Id"), "=",
                     F.New_Name (Id (Ancestors (Last))))
             else F.New_Binary
                    (Is_Ancestor (Last - 1), "or else",
                     F.New_Binary
                       (F.New_Name ("Interface_Id"), "=",
                        F.New_Name (Id (Ancestors (Last))))));
         --  Interface_Id is that of one of the ancestors up to Last, as
         --  "A or else B or else C", which needs no parentheses.

         function Has_Table return not null Syn.Node_Access
         is (F.New_Binary
               (F.New_Name ("Table"), "/=", F.New_Name ("null")));

         function Table_Declaration return not null Syn.Node_Access
         is (F.New_Object
               ("Table", F.New_Name ("Table_Access"),
                F.New_Call ("Table_Of", [Context_Name]),
                Is_Constant => True));

         function Slot_Of_Address (Address : String)
           return not null Syn.Node_Access
         is (F.New_Call ("Table.By_Address.Element", [F.New_Name (Address)]));
         --  The slot of the object at Address, which is in the table.

         function Is_Attached (Address : String)
           return not null Syn.Node_Access
         is (F.New_Binary
               (Has_Table, "and then",
                F.New_Call
                  ("Table.By_Address.Contains", [F.New_Name (Address)])));
         --  The context has a table, and the object at Address is in it.

         function Slot_Block
           (Slot_Value : not null Syn.Node_Access;
            Component  : String)
            return not null Syn.Node_Access
         is (F.New_Block
               (Declarations =>
                  [F.New_Object
                     ("Slot", F.New_Name ("Natural"), Slot_Value,
                      Is_Constant => True)],
                Statements   =>
                  [F.New_Return
                     (F.New_Name ("Table.Attached (Slot)." & Component))]));
         --  Return Component of the object in slot Slot_Value of the
         --  table. The block keeps each line short enough.

         Instance : constant Syn.Node_Array :=
           [F.New_Name (Instance_Name),
            F.New_Name ("Interface_Id"),
            F.New_Name ("Table.Attached (Slot).Identifier")];
         Ancestor_Cap : constant Syn.Node_Array :=
           [Call (Server & "Set_Instance_Cap",
                  Instance
                  & [F.New_Call
                       (Server & "Create_Endpoint",
                        [F.New_Name ("Interface_Id"),
                         F.New_Name ("Table.Attached (Slot).Identifier")])])];
         --  The ancestor's interface cap for the object, made the first
         --  time, as the handler of the object's interface cap makes it.
      begin
         Public_Part.Append
           (F.New_Interface_Type
              (Interface_Type,
               [F.New_Name (Object_Type (To_String (Item.Name)))],
               Is_Limited => True));
         Public_Part.Append (Attach);
         Public_Part.Append (Publish);
         Public_Part.Append (Interface_Cap);
         Public_Part.Append (Identifier_Of);
         Public_Part.Append (Cap_Of);

         Objects.Append
           (F.New_Access_Type
              ("Object_Access", F.New_Name (Interface_Type & "'Class"),
               Is_All => True));
         Objects.Append
           (F.New_Record_Type
              ("Attached_Object",
               [F.New_Component ("Object", F.New_Name ("Object_Access")),
                F.New_Component
                  ("Identifier",
                   F.New_Name ("Rose.Objects.Capability_Identifier"),
                   F.New_Integer_Literal (0)),
                F.New_Component
                  ("Cap", F.New_Name (Capability_Name),
                   F.New_Name ("Rose.Capabilities.Null_Capability"))]
               & (if Resource
                  then [F.New_Component
                          ("Retired", F.New_Name ("Boolean"),
                           F.New_Name ("False"))]
                  else Syn.No_Nodes)));
         Objects.Append
           (F.New_Raw
              ("package Attached_Vectors is" & ASCII.LF
               & "  new Ada.Containers.Vectors (Natural, Attached_Object);"));
         Objects.Append
           (F.New_Raw
              ("package Address_Maps is" & ASCII.LF
               & "  new Ada.Containers.Ordered_Maps" & ASCII.LF
               & "    (System.Address, Natural, System." & '"' & "<" & '"'
               & ");"));
         Objects.Append
           (F.New_Raw
              ("package Identifier_Maps is" & ASCII.LF
               & "  new Ada.Containers.Ordered_Maps" & ASCII.LF
               & "    (Rose.Objects.Capability_Identifier, Natural," & ASCII.LF
               & "     Rose.Objects." & '"' & "<" & '"' & ");"));
         Objects.Append
           (F.New_Raw
              ("type Attached_Table is" & ASCII.LF
               & "  new Rose.Server.Interface_Table with" & ASCII.LF
               & "   record" & ASCII.LF
               & "      Attached        : Attached_Vectors.Vector;"
               & ASCII.LF
               & "      By_Address      : Address_Maps.Map;" & ASCII.LF
               & "      By_Identifier   : Identifier_Maps.Map;" & ASCII.LF
               & "      Server_Instance : Rose.Server.Server_Instance;"
               & ASCII.LF
               & "   end record;"));
         Objects.Append
           (F.New_Access_Type
              ("Table_Access", F.New_Name ("Attached_Table"),
               Is_All => True));

         Handler_Specs.Append (Table_Of);
         Handler_Specs.Append (Find);
         Handler_Specs.Append (Owns);

         --  The conversion checks the tag, and keeps null.

         Bodies.Add
           ("Table_Of",
            F.New_Expression_Function
              (Table_Of,
               F.New_Call
                 ("Table_Access",
                  [F.New_Call
                     (Server & "Table",
                      [Context_Name, F.New_Name (Id (Item))])])));

         --  The first object attached to a context makes its table, and
         --  registers the handlers. An object is attached at a new slot at
         --  the end, or for a resource at the first free one, since a
         --  released object frees its slot. Its identifier is the
         --  process's, not the slot's.

         declare
            Slot     : constant String :=
              (if Resource then "Slot" else "Table.Attached.Last_Index");
            Next     : constant not null Syn.Node_Access :=
              Call ("Table.Attached.Append",
                    [F.New_Raw ("Attached_Object'(others => <>)")]);
         begin
            Bodies.Add
              ("Attach",
               F.New_Subprogram_Body
                 (Specification => Attach,
                  Declarations  =>
                    [F.New_Use ("Rose.Objects.Capability_Identifier",
                                Use_Type => True),
                     F.New_Object
                       ("Table", F.New_Name ("Table_Access"),
                        F.New_Call ("Table_Of", [Context_Name]))]
                    & (if Resource
                       then [F.New_Object ("Slot", F.New_Name ("Natural"))]
                       else Syn.No_Nodes),
                  Statements    =>
                    [F.New_If
                       (Condition =>
                          F.New_Binary
                            (F.New_Name ("Table"), "=", F.New_Name ("null")),
                        Then_Part =>
                          [F.New_Assignment
                             (F.New_Name ("Table"),
                              F.New_Name ("new Attached_Table")),
                           Call (Server & "Add_Table",
                                 [Context_Name,
                                  F.New_Name (Id (Item)),
                                  F.New_Call
                                    (Server & "Interface_Table_Access",
                                     [F.New_Name ("Table")])])]
                          & Registrations
                          & Member_Declarations)]
                    & (if Resource
                       then [F.New_Assignment
                               (F.New_Name ("Slot"),
                                F.New_Call
                                  ("Free_Slot", [F.New_Name ("Table")])),
                             F.New_If
                               (Condition =>
                                  F.New_Binary
                                    (F.New_Name ("Slot"), "=", Count),
                                Then_Part => [Next])]
                       else [Next])
                    & [F.New_Assignment
                         (F.New_Name ("Table.Attached (" & Slot & ").Object"),
                          F.New_Call
                            ("Object_Access", [F.New_Name ("Object")])),
                       F.New_If
                         (Condition =>
                            F.New_Binary
                              (F.New_Name ("Identifier"), "=",
                               F.New_Integer_Literal (0)),
                          Then_Part =>
                            [F.New_Assignment
                               (F.New_Name
                                  ("Table.Attached (" & Slot
                                   & ").Identifier"),
                                F.New_Name (Server & "New_Identifier"))],
                          Else_Part =>
                            [F.New_Assignment
                               (F.New_Name
                                  ("Table.Attached (" & Slot
                                   & ").Identifier"),
                                F.New_Name ("Identifier"))]),
                       F.New_Assignment
                         (F.New_Name ("Table.Attached (" & Slot & ").Cap"),
                          F.New_Call
                            (Server & "Create_Endpoint",
                             [F.New_Name (Id (Item)),
                              F.New_Name
                                ("Table.Attached (" & Slot
                                 & ").Identifier")])),
                       Call ("Table.By_Address.Include",
                             [F.New_Name ("Object.all'Address"),
                              F.New_Name (Slot)]),
                       Call ("Table.By_Identifier.Include",
                             [F.New_Name
                                ("Table.Attached (" & Slot
                                 & ").Identifier"),
                              F.New_Name (Slot)])]));
         end;

         if Resource then
            Add_Release_Support;
         end if;

         --  Cap_Of gives an object's cap for the interface, or for one of
         --  its ancestors, for the cap functions of a served object. It
         --  finds the object by its address, since the object is passed
         --  by reference.

         Bodies.Add
           ("Cap_Of",
            F.New_Subprogram_Body
              (Specification => Cap_Of,
               Declarations  =>
                 [F.New_Use ("Rose.Objects.Endpoint_Id", Use_Type => True),
                  Table_Declaration],
               Statements    =>
                 [F.New_If
                    (Condition => Is_Attached ("Object'Address"),
                     Then_Part =>
                       [F.New_Block
                          (Declarations =>
                             [F.New_Object
                                ("Slot", F.New_Name ("Natural"),
                                 Slot_Of_Address ("Object'Address"),
                                 Is_Constant => True)],
                           Statements   =>
                             [F.New_If
                                (Condition =>
                                   F.New_Binary
                                     (F.New_Name ("Interface_Id"), "=",
                                      F.New_Name (Id (Item))),
                                 Then_Part =>
                                   [F.New_Return
                                      (F.New_Name
                                         ("Table.Attached (Slot).Cap"))],
                                 Else_Part =>
                                   (if Ancestors.Is_Empty
                                    then Syn.No_Nodes
                                    else
                                      [F.New_If
                                         (Condition =>
                                            Is_Ancestor
                                              (Ancestors.Last_Index),
                                          Then_Part =>
                                            [F.New_If
                                               (Condition =>
                                                  F.New_Unary
                                                    ("not",
                                                     F.New_Call
                                                       (Server
                                                        & "Has_Instance",
                                                        Instance)),
                                                Then_Part => Ancestor_Cap),
                                             F.New_Return
                                               (F.New_Call
                                                  (Server
                                                   & "Get_Instance_Cap",
                                                   Instance))])]))])]),
                  F.New_Raise
                    (F.New_Name ("Rose.Interfaces.Objects.Not_Served"),
                     F.New_String_Literal (Package_Name & ".Cap_Of"))]));

         Bodies.Add
           ("Find",
            F.New_Subprogram_Body
              (Specification => Find,
               Declarations  =>
                 [F.New_Use ("Rose.Objects.Capability_Identifier",
                             Use_Type => True),
                  Table_Declaration],
               Statements    =>
                 [F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Table"), "=", F.New_Name ("null")),
                     Then_Part => [F.New_Return (F.New_Name ("null"))]),
                  F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Identifier"), "=",
                          F.New_Integer_Literal (0)),
                     Then_Part =>
                       [F.New_If
                          (Condition =>
                             F.New_Name ("Table.Attached.Is_Empty"),
                           Then_Part => [F.New_Return (F.New_Name ("null"))]),
                        F.New_Return
                          (F.New_Name ("Table.Attached (0).Object"))]),
                  F.New_If
                    (Condition =>
                       F.New_Call
                         ("Table.By_Identifier.Contains",
                          [F.New_Name ("Identifier")]),
                     Then_Part =>
                       [Slot_Block
                          (F.New_Call
                             ("Table.By_Identifier.Element",
                              [F.New_Name ("Identifier")]),
                           "Object")]),
                  F.New_Return (F.New_Name ("null"))]));

         Bodies.Add
           ("Owns",
            F.New_Expression_Function
              (Owns,
               F.New_Binary
                 (F.New_Call
                    ("Find", [Context_Name, F.New_Name ("Identifier")]),
                  "/=", F.New_Name ("null"))));

         Bodies.Add
           ("Interface_Cap",
            F.New_Subprogram_Body
              (Specification => Interface_Cap,
               Declarations  => [Table_Declaration],
               Statements    =>
                 [F.New_If
                    (Condition => Is_Attached ("Object.all'Address"),
                     Then_Part =>
                       [Slot_Block
                          (Slot_Of_Address ("Object.all'Address"), "Cap")]),
                  F.New_Return
                    (F.New_Name ("Rose.Capabilities.Null_Capability"))]));

         Bodies.Add
           ("Identifier_Of",
            F.New_Subprogram_Body
              (Specification => Identifier_Of,
               Declarations  => [Table_Declaration],
               Statements    =>
                 [F.New_If
                    (Condition => Is_Attached ("Object.all'Address"),
                     Then_Part =>
                       [Slot_Block
                          (Slot_Of_Address ("Object.all'Address"),
                           "Identifier")]),
                  F.New_Return (F.New_Integer_Literal (0))]));

         Bodies.Add
           ("Publish",
            F.New_Subprogram_Body
              (Specification => Publish,
               Statements    =>
                 [Call ("Attach", [Context_Name, F.New_Name ("Object")]),
                  Call (Server & "Publish_Interface",
                        [F.New_Call
                           ("Interface_Cap",
                            [Context_Name, F.New_Name ("Object")])])]));
      end Add_Attached_Objects;

      -----------------------
      -- Add_Get_Interface --
      -----------------------

      --  Invoking the interface cap of For_Interface returns a cap for each
      --  of its subprograms, including those it inherits. They are sent in
      --  the order of Support.Subprograms (For_Interface), which is the
      --  order of the index constants in its interface package. An
      --  instanced server has one endpoint for each subprogram and
      --  identifier, which it creates the first time it is needed.
      --
      --  An invocation carries at most Rose.Invocation.Max_Capabilities
      --  caps (Rose #234), so they are sent a page at a time: a second
      --  word gives the index of the first cap of the page, 0 if there is
      --  none, and a third the number of caps wanted, the limit if there
      --  is none. The reply has the caps from the first, up to that
      --  number and the limit, so a client can ask for exactly the caps
      --  it will keep. An index past the last subprogram is an error.
      --
      --  An invocation with a word N > 0 asks instead for the interface
      --  cap of the Nth of Idle.Hierarchy.Ancestors (For_Interface). That
      --  cap gives only the ancestor's subprograms, so a client narrowed
      --  to the ancestor (see the client's conversions) can be sent to
      --  another process. The user target asks the object for it, with
      --  the ancestor's X_Cap function, so that a server can give a more
      --  capable interface whose caps start with the ancestor's, as Rose's
      --  file command gives Text.Lines for File (Rose ADR 0047, #1156).

      procedure Add_Get_Interface
        (For_Interface : Idle.Syntax.Interface_Declaration)
      is
         Sent : constant Idle.Syntax.Subprogram_Vectors.Vector :=
           Support.Subprograms (For_Interface);

         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             (Get_Interface (For_Interface), Handler_Spec_Parameters);

         Ancestors : constant Idle.Hierarchy.Interface_Vectors.Vector :=
           Idle.Hierarchy.Ancestors (For_Interface);

         function Send_Ancestor_Cap
           (Ancestor : Idle.Syntax.Interface_Declaration)
            return Syn.Node_Array;
         --  Send the interface cap of Ancestor, for the same identifier.

         -----------------------
         -- Send_Ancestor_Cap --
         -----------------------

         function Send_Ancestor_Cap
           (Ancestor : Idle.Syntax.Interface_Declaration)
            return Syn.Node_Array
         is
            Instance : constant Syn.Node_Array :=
              [F.New_Name (Instance_Name),
               F.New_Name (Interface_Name (Ancestor)),
               F.New_Name ("Identifier")];
         begin
            if User then
               return
                 [Call (System_Calls & "Send_Cap",
                        [F.New_Name ("Parameters"),
                         F.New_Name
                           ("Object."
                            & Support.Cap_Function
                                (To_String (Ancestor.Name)))])];
            end if;

            return
              [F.New_If
                 (Condition =>
                    F.New_Unary
                      ("not", F.New_Call (Server & "Has_Instance", Instance)),
                  Then_Part =>
                    [Call (Server & "Set_Instance_Cap",
                           Instance
                           & [F.New_Call
                                (Server & "Create_Endpoint",
                                 [F.New_Name (Interface_Name (Ancestor)),
                                  F.New_Name ("Identifier")])])]),
               Call (System_Calls & "Send_Cap",
                     [F.New_Name ("Parameters"),
                      F.New_Call (Server & "Get_Instance_Cap", Instance)])];
         end Send_Ancestor_Cap;

         function Send_Cap
           (Subprogram : Idle.Syntax.Subprogram)
            return Syn.Node_Array;
         --  Send the cap of the endpoint of Subprogram.

         --------------
         -- Send_Cap --
         --------------

         function Send_Cap
           (Subprogram : Idle.Syntax.Subprogram)
            return Syn.Node_Array
         is
            Instance : constant Syn.Node_Array :=
              [F.New_Name (Instance_Name),
               F.New_Name (Endpoint_Name (Subprogram)),
               F.New_Name ("Identifier")];
            Instance_Cap : constant Syn.Node_Array :=
              [F.New_If
                 (Condition =>
                    F.New_Unary
                      ("not",
                       F.New_Call (Server & "Has_Instance", Instance)),
                  Then_Part =>
                    [Call (Server & "Set_Instance_Cap",
                           Instance
                           & [F.New_Call
                                (Server & "Create_Endpoint",
                                 [F.New_Name (Endpoint_Name (Subprogram)),
                                  F.New_Name ("Identifier")])])]),
               F.New_Assignment
                 (F.New_Name ("Cap"),
                  F.New_Call (Server & "Get_Instance_Cap", Instance))];
            --  The cap for the identifier, made the first time.
            Send : constant not null Syn.Node_Access :=
              Call (System_Calls & "Send_Cap",
                    [F.New_Name ("Parameters"), F.New_Name ("Cap")]);
         begin
            if User then
               return Instance_Cap & [Send];
            else
               return
                 [F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name (Cap_Object (Subprogram)), "=",
                          F.New_Name ("Rose.Capabilities.Null_Capability")),
                     Then_Part => Instance_Cap,
                     Else_Part =>
                       [F.New_Assignment
                          (F.New_Name ("Cap"),
                           F.New_Name (Cap_Object (Subprogram)))]),
                  Send];
            end if;
         end Send_Cap;

         Declarations : Node_List;
         Statements   : Node_List;
         Reply        : Node_List;
         --  What follows Initialize_Reply: the caps, or an error.
         Own_Caps     : Node_List;

      begin
         Handler_Specs.Append (Specification);

         if not Sent.Is_Empty or else not Ancestors.Is_Empty then
            if not User then
               --  To compare with the caps that are not instanced.
               Declarations.Append
                 (F.New_Use
                    ("Rose.Capabilities.Capability", Use_Type => True));
            end if;
            Declarations.Append
              (F.New_Object ("Cap", F.New_Name (Capability_Name)));
            Declarations.Append
              (F.New_Object
                 ("Identifier",
                  F.New_Name ("Rose.Objects.Capability_Identifier"),
                  F.New_Name ("Parameters.Identifier"),
                  Is_Constant => True));
            if User and then not Sent.Is_Empty then
               --  The instance caps are in the context's table, which
               --  has the object, since Owns found it.
               Declarations.Append
                 (F.New_Object
                    ("Table", F.New_Name ("Table_Access"),
                     F.New_Call
                       ("Table_Of", [F.New_Name (Context_Parameter_Name)]),
                     Is_Constant => True));
            end if;
         elsif User then
            Declarations.Append
              (F.New_Raw
                 ("pragma Unreferenced (" & Context_Parameter_Name & ");"));
         end if;

         if User and then not Ancestors.Is_Empty then
            --  The object, which an ancestor's cap is asked of. Owns
            --  found it, so Find does.
            Declarations.Append
              (F.New_Object
                 ("Object", F.New_Name ("Object_Access"),
                  F.New_Call
                    ("Find",
                     [F.New_Name (Context_Parameter_Name),
                      F.New_Name ("Identifier")]),
                  Is_Constant => True));
         end if;

         if not Ancestors.Is_Empty then
            Declarations.Append
              (F.New_Object
                 ("Ancestor", F.New_Name ("Natural"),
                  F.New_Integer_Literal (0)));
            --  The word is read before Initialize_Reply clears it.
            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Call
                      ("Parameters.Control.Flags",
                       [F.New_Name ("Rose.Invocation.Send_Words")]),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("Ancestor"),
                        F.New_Call
                          ("Natural",
                           [F.New_Call
                              ("Parameters.Data",
                               [F.New_Integer_Literal (0)])]))]));
         end if;

         if not Sent.Is_Empty then
            Declarations.Append
              (F.New_Object
                 ("First", F.New_Name ("Natural"),
                  F.New_Integer_Literal (0)));
            --  The index of the first cap of the page.
            Declarations.Append
              (F.New_Object
                 ("Page", F.New_Name ("Natural"),
                  F.New_Name ("Rose.Invocation.Max_Capabilities")));
            --  The number of caps in the page.
            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Call
                         ("Rose.Invocation.Sent_Word_Count",
                          [F.New_Name ("Parameters")]),
                       ">=", F.New_Integer_Literal (2)),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("First"),
                        F.New_Call
                          ("Natural",
                           [F.New_Call
                              ("Parameters.Data",
                               [F.New_Integer_Literal (1)])]))]));
            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Call
                         ("Rose.Invocation.Sent_Word_Count",
                          [F.New_Name ("Parameters")]),
                       ">=", F.New_Integer_Literal (3)),
                  Then_Part =>
                    [F.New_Assignment
                       (F.New_Name ("Page"),
                        F.New_Call
                          ("Natural'Min",
                           [F.New_Name ("Page"),
                            F.New_Call
                              ("Natural",
                               [F.New_Call
                                  ("Parameters.Data",
                                   [F.New_Integer_Literal (2)])])]))]));
         end if;

         Statements.Append
           (Call (System_Calls & "Initialize_Reply",
                  [F.New_Name ("Parameters"),
                   F.New_Name ("Parameters.Reply_Cap")]));

         if not Sent.Is_Empty then
            declare
               First : constant not null Syn.Node_Access :=
                 F.New_Name ("First");
               Page  : Node_List;
               --  The sends of the caps, each if it is in the page.
            begin
               --  The position of each cap is its subprogram's place in
               --  Sent, which is For_Interface's own order. It isn't the
               --  index constant that the server package sees: when
               --  For_Interface is an ancestor, that is the descendant's.
               for Position in 0 .. Natural (Sent.Length) - 1 loop
                  declare
                     Subprogram : Idle.Syntax.Subprogram renames
                       Sent (Sent.First_Index + Position);
                     Index : constant not null Syn.Node_Access :=
                       F.New_Integer_Literal
                         (Long_Long_Long_Integer (Position));
                  begin
                     Page.Append
                       (F.New_If
                          --  A membership test: "First <= 0" is a
                          --  constant condition to GNAT.
                          (Condition =>
                             F.New_Binary
                               (Index, "in",
                                F.New_Binary
                                  (First, "..",
                                   F.New_Binary
                                     (F.New_Binary
                                        (First, "+", F.New_Name ("Page")),
                                      "-", F.New_Integer_Literal (1)))),
                           Then_Part => Send_Cap (Subprogram)));
                  end;
               end loop;
               Own_Caps.Append
                 (F.New_If
                    (Condition =>
                       F.New_Binary
                         (First, ">=",
                          F.New_Integer_Literal
                            (Long_Long_Long_Integer (Sent.Length))),
                     Then_Part =>
                       [Call (System_Calls & "Send_Error",
                              [F.New_Name ("Parameters"),
                               F.New_Name
                                 ("Rose.Invocation.Invalid_Operation")])],
                     Else_Part => Page.To_Array));
            end;
         end if;

         if Ancestors.Is_Empty then
            for Statement of Own_Caps.To_Array loop
               Reply.Append (Statement);
            end loop;
         else
            --  if Ancestor = 0 then the caps of the subprograms, elsif
            --  Ancestor = N then the interface cap of the Nth ancestor,
            --  else an error.

            declare
               function Choose (Index : Positive) return Syn.Node_Array;
               --  Send the cap of the ancestor numbered Ancestor, trying
               --  the ancestors from Index on.

               ------------
               -- Choose --
               ------------

               function Choose (Index : Positive) return Syn.Node_Array is
               begin
                  if Index > Natural (Ancestors.Length) then
                     return
                       [Call (System_Calls & "Send_Error",
                              [F.New_Name ("Parameters"),
                               F.New_Name
                                 ("Rose.Invocation.Invalid_Operation")])];
                  else
                     return
                       [F.New_If
                          (Condition =>
                             F.New_Binary
                               (F.New_Name ("Ancestor"), "=",
                                F.New_Integer_Literal
                                  (Long_Long_Long_Integer (Index))),
                           Then_Part =>
                             Send_Ancestor_Cap (Ancestors (Index)),
                           Else_Part => Choose (Index + 1))];
                  end if;
               end Choose;

            begin
               Reply.Append
                 (F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Ancestor"), "=",
                          F.New_Integer_Literal (0)),
                     Then_Part => Own_Caps.To_Array,
                     Else_Part => Choose (1)));
            end;
         end if;

         --  The kernel target makes the caps of an identifier the
         --  first time it is asked for them, so it asks the server's
         --  Owns function first, if there is one: a client can ask
         --  with the cap of an object that is gone, and the caps made
         --  for it would never be removed (Rose #967). The user target
         --  dispatches only the identifiers that Owns finds.

         if User or else (Sent.Is_Empty and then Ancestors.Is_Empty) then
            for Statement of Reply.To_Array loop
               Statements.Append (Statement);
            end loop;
         else
            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Binary
                         (F.New_Name ("Local_Owns"), "/=",
                          F.New_Name ("null")),
                       "and then",
                       F.New_Unary
                         ("not",
                          F.New_Call
                            ("Local_Owns",
                             [F.New_Name ("Identifier")]))),
                  Then_Part =>
                    [Call (System_Calls & "Send_Error",
                           [F.New_Name ("Parameters"),
                            F.New_Name
                              ("Rose.Invocation.Invalid_Object")])],
                  Else_Part => Reply.To_Array));
         end if;

         Bodies.Add
           (Get_Interface (For_Interface),
            F.New_Subprogram_Body
              (Specification => Specification,
               Declarations  => Declarations.To_Array,
               Statements    => Statements.To_Array));
      end Add_Get_Interface;

      -----------------
      -- Add_Getters --
      -----------------

      procedure Add_Getters is
      begin
         for Subprogram of Subprograms loop
            declare
               Getter : constant String := "Get_" & Cap_Object (Subprogram);
               Specification : constant not null Syn.Node_Access :=
                 F.New_Function (Getter, F.New_Name (Capability_Name));
            begin
               Public_Part.Append (Specification);
               Bodies.Add
                 (Getter,
                  F.New_Expression_Function
                    (Specification, F.New_Name (Cap_Object (Subprogram))));
            end;
         end loop;
      end Add_Getters;

      -----------------
      -- Add_Handler --
      -----------------

      --  Words arrive in data words and caps in cap slots, each in the
      --  order of the parameters; a string or array is the invocation
      --  buffer, used in place, and a cap array is every remaining cap.
      --  The reply holds the out values, in order, then the function
      --  result; a cap or interface result is a cap, and a string result
      --  is written to the buffer and its length sent as a data word.

      procedure Add_Handler (Member : Idle.Hierarchy.Member) is
         use all type Types.Category;

         Subprogram     : Idle.Syntax.Subprogram renames Member.Subprogram;
         Result         : constant Types.Type_Info :=
           (if Subprogram.Is_Function
            then Types.Resolve (Member.Owner, Subprogram.Result, User)
            else (others => <>));
         Returns_String : constant Boolean :=
           Subprogram.Is_Function and then Result.Category = String_Value;
         Returns_Record : constant Boolean :=
           Subprogram.Is_Function and then Result.Category = Record_Value;
         --  A record result is encoded in the buffer, and its length sent
         --  as a data word (idle#113).

         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure (Handle (Subprogram), Handler_Spec_Parameters);

         Storage_Info : constant Types.Type_Info :=
           (Category       => Storage_Value,
            Encoding       => Types.Not_A_Word,
            Ada_Name       =>
              To_Unbounded_String ("System.Storage_Elements.Storage_Array"),
            Unit           => To_Unbounded_String ("System.Storage_Elements"),
            Interface_Name => Null_Unbounded_String,
            Signed_Root    => False,
            Machine_Root   => False);
         --  The type of the buffer that holds a record's encoding.

         function Parameters return not null Syn.Node_Access
         is (F.New_Name ("Parameters"));

         function Literal (Value : Natural) return not null Syn.Node_Access
         is (F.New_Integer_Literal (Long_Long_Long_Integer (Value)));

         function Buffer_Overlay
           (Object_Name : String;
            Object_Type : not null Syn.Node_Access)
            return not null Syn.Node_Access
         is (F.New_Object
               (Object_Name, Object_Type,
                Aspects =>
                  [F.New_Aspect ("Import"),
                   F.New_Aspect
                     ("Address", F.New_Name ("Parameters.Buffer_Address"))]));
         --  An object of type Object_Type at the invocation buffer.

         function Sent_Buffer_Length return not null Syn.Node_Access
         is (F.New_Call
               ("Rose.Invocation.Sent_Buffer_Length", [Parameters]));
         --  The length of the buffer that the call sent, 0 if it sent none,
         --  so that a call without one gives an empty string or array
         --  rather than whatever Buffer_Length held (rose#892).

         function String_Type return not null Syn.Node_Access
         is (F.New_Call
               ("String",
                [F.New_Binary
                   (Literal (1), "..",
                    F.New_Call
                      ("Natural", [Sent_Buffer_Length]))]));

         function Storage_Type
           (Info   : Types.Type_Info;
            Length : not null Syn.Node_Access)
            return not null Syn.Node_Access
         is (F.New_Call
               (To_String (Info.Ada_Name),
                [F.New_Binary
                   (Literal (1), "..",
                    (if Types.Is_Stream_Array (Info)
                     then F.New_Call
                            ("Ada.Streams.Stream_Element_Offset", [Length])
                     else Length))]));
         --  The array type Info, from 1 to Length, a Storage_Count: a
         --  Storage_Array, or for the user target a Stream_Element_Array
         --  (idle#77).

         Packed : constant Boolean :=
           Types.Packs_Buffers (Member.Owner, Subprogram);
         --  The in strings and arrays are items in the buffer (idle#58).

         Next_Item : Positive := 1;

         procedure Add_Item_Overlay
           (Object_Name : String;
            Info        : Types.Type_Info);
         --  Declare Object_Name, a string or an array of type Info, at the
         --  next item in the invocation buffer.

         Declarations : Node_List;
         Arguments    : Node_List;
         Statements   : Node_List;
         Reply        : Node_List;
         Result_Call  : Syn.Node_Access;
         --  For the user target, the call of a function whose result is
         --  an interface, which initializes Result in a block that holds
         --  the reply.
         Next_Word    : Types.Word_Position := Types.First_Word;
         Next_Cap     : Natural := 0;
         Takes_Caps   : Boolean := False;
         --  Set if the call brings caps: an array of them, or Next_Cap is
         --  past zero.

         --  The kernel puts the caps that come with a call in the server's
         --  table before the server runs, so when the call fails they are
         --  the server's to delete (idle#95). They are copied at the
         --  start, before the reply can change Parameters, and deleted if
         --  there is no object or an exception is raised. An operation
         --  that raises must not keep them.

         function Received_Declarations return Syn.Node_Array
         is (if not Takes_Caps
             then Syn.No_Nodes
             else [F.New_Object
                     ("Received",
                      F.New_Call
                        (Capability_Name & "_Array",
                         [F.New_Binary
                            (Literal (1), "..",
                             F.New_Name
                               ("Rose.Invocation.Max_Capabilities"))])),
                   F.New_Object
                     ("Received_Count", F.New_Name ("Natural"),
                      F.New_Call
                        (System_Calls & "Copy_Received_Caps",
                         [Parameters, Literal (0), F.New_Name ("Received")]),
                      Is_Constant => True)]);

         function Delete_Received return Syn.Node_Array
         is (if not Takes_Caps
             then Syn.No_Nodes
             else [F.New_For_Of_Loop
                     ("Cap",
                      F.New_Call
                        ("Received",
                         [F.New_Binary
                            (Literal (1), "..",
                             F.New_Name ("Received_Count"))]),
                      [Call (System_Calls & "Delete_Cap",
                             [F.New_Name ("Cap")])])]);

         ----------------------
         -- Add_Item_Overlay --
         ----------------------

         procedure Add_Item_Overlay
           (Object_Name : String;
            Info        : Types.Type_Info)
         is
            Item_Name : constant String := Object_Name & "_Item";
            Length    : constant not null Syn.Node_Access :=
              F.New_Name (Item_Name & ".Length");
         begin
            Declarations.Append
              (F.New_Object
                 (Item_Name, F.New_Name (System_Calls & "Buffer_Item"),
                  F.New_Call
                    (System_Calls & "Get_Buffer_Item",
                     [Parameters, Literal (Next_Item)]),
                  Is_Constant => True));
            Declarations.Append
              (F.New_Object
                 (Object_Name,
                  (if Info.Category = String_Value
                   then F.New_Call
                          ("String",
                           [F.New_Binary
                              (Literal (1), "..",
                               F.New_Call ("Natural", [Length]))])
                   else Storage_Type (Info, Length)),
                  Aspects =>
                    [F.New_Aspect ("Import"),
                     F.New_Aspect
                       ("Address", F.New_Name (Item_Name & ".Address"))]));
            Next_Item := Next_Item + 1;
         end Add_Item_Overlay;

      begin
         Handler_Specs.Append (Specification);
         if User then
            Declarations.Append
              (F.New_Object
                 ("Object", F.New_Name ("Object_Access"),
                  F.New_Call
                    ("Find",
                     [F.New_Name (Context_Parameter_Name),
                      F.New_Name ("Parameters.Identifier")]),
                  Is_Constant => True));
         else
            Arguments.Append (F.New_Name ("Parameters.Identifier"));
         end if;

         for Parameter of Subprogram.Parameters loop
            declare
               Info        : constant Types.Type_Info :=
                 Types.Resolve (Member.Owner, Parameter.Of_Type, User);
               Object_Name : constant String := Name (Parameter);
               Object_Type : constant not null Syn.Node_Access :=
                 F.New_Name (Server_Type_Of (Info));
               Argument    : constant Syn.Node_Access :=
                 F.New_Name (Object_Name);
            begin
               if Info.Category = Record_Value then
                  --  The record is decoded from its encoding, or for an
                  --  out record, encoded in the buffer after the call.
                  Body_Context.Add ("System.Storage_Elements");
                  if Packed and then Parameter.Mode = Idle.Syntax.In_Mode
                  then
                     Add_Item_Overlay (Object_Name & "_Buffer", Storage_Info);
                  else
                     Declarations.Append
                       (Buffer_Overlay
                          (Object_Name & "_Buffer",
                           Storage_Type (Storage_Info, Sent_Buffer_Length)));
                  end if;
                  if Parameter.Mode = Idle.Syntax.In_Mode then
                     Declarations.Append
                       (F.New_Object
                          (Object_Name, Object_Type,
                           F.New_Call
                             (To_String (Info.Unit) & ".Decode",
                              [F.New_Name (Object_Name & "_Buffer")]),
                           Is_Constant => True));
                  else
                     Declarations.Append
                       (F.New_Object (Object_Name, Object_Type));
                     Declarations.Append
                       (F.New_Object
                          (Object_Name & "_Last",
                           F.New_Name
                             ("System.Storage_Elements.Storage_Offset"),
                           Literal (0)));
                  end if;
               elsif Packed and then Parameter.Mode = Idle.Syntax.In_Mode
                 and then Types.Is_Buffer (Info)
               then
                  Add_Item_Overlay (Object_Name, Info);
               else
                  case Info.Category is
                     when Word_Value | Double_Word_Value =>
                        if Parameter.Mode = Idle.Syntax.Out_Mode then
                           Declarations.Append
                             (F.New_Object (Object_Name, Object_Type));
                        else
                           Declarations.Append
                             (F.New_Object
                                (Object_Name, Object_Type,
                                 Types.Decode
                                   (F, Info, "Parameters", Next_Word),
                                 Is_Constant =>
                                   Parameter.Mode = Idle.Syntax.In_Mode));
                           Next_Word := Types.Next (Next_Word, Info);
                        end if;
                     when Capability_Value | Interface_Value =>
                        if User and then Info.Category = Interface_Value then
                           --  A client of the interface, which the object can
                           --  call, or for an out interface opens.
                           Declarations.Append
                             (F.New_Object
                                (Object_Name,
                                 F.New_Name (To_String (Info.Ada_Name)),
                                 (if Parameter.Mode = Idle.Syntax.Out_Mode
                                  then null
                                  else F.New_Call
                                         (To_String (Info.Unit) & ".From_Cap",
                                          [Sent_Cap (Literal (Next_Cap))]))));
                           if Parameter.Mode /= Idle.Syntax.Out_Mode then
                              Next_Cap := Next_Cap + 1;
                           end if;
                        elsif Parameter.Mode = Idle.Syntax.Out_Mode then
                           Declarations.Append
                             (F.New_Object
                                (Object_Name, Object_Type,
                                 F.New_Name
                                   ("Rose.Capabilities.Null_Capability")));
                        else
                           Declarations.Append
                             (F.New_Object
                                (Object_Name, Object_Type,
                                 Sent_Cap (Literal (Next_Cap)),
                                 Is_Constant =>
                                   Parameter.Mode = Idle.Syntax.In_Mode));
                           Next_Cap := Next_Cap + 1;
                        end if;
                     when String_Value =>
                        if User and then Parameter.Mode /= Idle.Syntax.In_Mode
                        then
                           --  A text, from the buffer for an in out string,
                           --  which is copied to the buffer for the reply.
                           Declarations.Append
                             (Buffer_Overlay (Object_Name & "_Buffer",
                                              String_Type));
                           Declarations.Append
                             (F.New_Object
                                (Object_Name, F.New_Name (Text_Name),
                                 (if Parameter.Mode = Idle.Syntax.Out_Mode
                                  then null
                                  else F.New_Call
                                         ("Rose.Texts.To_Text",
                                          [F.New_Name
                                             (Object_Name & "_Buffer")]))));
                        else
                           Declarations.Append
                             (Buffer_Overlay (Object_Name, String_Type));
                        end if;
                        if Parameter.Mode /= Idle.Syntax.In_Mode then
                           Declarations.Append
                             (F.New_Object
                                (Object_Name & "_Last", F.New_Name ("Natural"),
                                 Literal (0)));
                        end if;
                     when Storage_Value =>
                        Declarations.Append
                          (Buffer_Overlay
                             (Object_Name,
                              Storage_Type (Info, Sent_Buffer_Length)));
                     when Record_Value | Unknown =>
                        raise Program_Error;
                  end case;
               end if;
               Arguments.Append (Argument);
               if Info.Category = String_Value
                 and then Parameter.Mode /= Idle.Syntax.In_Mode
                 and then not User
               then
                  Arguments.Append (F.New_Name (Object_Name & "_Last"));
               end if;
            end;
         end loop;

         Takes_Caps := Takes_Caps or else Next_Cap > 0;

         if Returns_Record then
            Body_Context.Add ("System.Storage_Elements");
            Declarations.Append
              (Buffer_Overlay
                 ("Result_Buffer",
                  Storage_Type (Storage_Info, Sent_Buffer_Length)));
            Declarations.Append
              (F.New_Object
                 ("Result_Last",
                  F.New_Name ("System.Storage_Elements.Storage_Offset"),
                  Literal (0)));
         end if;

         if Returns_String then
            Declarations.Append
              (F.New_Object
                 ("Last", F.New_Name ("Natural"), Literal (0)));
            Declarations.Append (Buffer_Overlay ("Result", String_Type));
            if not User then
               Arguments.Append (F.New_Name ("Result"));
               Arguments.Append (F.New_Name ("Last"));
            end if;
         end if;

         if User then
            --  An identifier with no object is an error, as in
            --  Rose.Server for an endpoint with no handler.

            Statements.Append
              (F.New_If
                 (Condition =>
                    F.New_Binary
                      (F.New_Name ("Object"), "=", F.New_Name ("null")),
                  Then_Part =>
                    Delete_Received
                    & [Call (System_Calls & "Initialize_Reply",
                             [Parameters,
                              F.New_Name ("Parameters.Reply_Cap")]),
                       Call (System_Calls & "Send_Error",
                             [Parameters,
                              F.New_Name
                                ("Rose.Invocation.Invalid_Operation")]),
                       F.New_Return]));

            declare
               Callee : constant String := "Object." & Name (Subprogram);
               Value  : constant not null Syn.Node_Access :=
                 (if Arguments.To_Array'Length = 0
                  then F.New_Name (Callee)
                  else F.New_Call (Callee, Arguments.To_Array));
            begin
               if Subprogram.Is_Function
                 and then Result.Category = Interface_Value
               then
                  Result_Call := Value;
               elsif Returns_String then
                  --  The string is copied to the buffer, as much as fits.
                  Statements.Append
                    (Call ("Rose.Texts.Copy",
                           [Value, F.New_Name ("Result"),
                            F.New_Name ("Last")]));
               elsif Subprogram.Is_Function then
                  Declarations.Append
                    (F.New_Object
                       ("Result", F.New_Name (Server_Type_Of (Result))));
                  Statements.Append
                    (F.New_Assignment (F.New_Name ("Result"), Value));
               else
                  Statements.Append (F.New_Call_Statement (Value));
                  if Is_Release (Member) then
                     --  The object is gone: free its slot (Rose ADR 0010).
                     Statements.Append
                       (Call ("Detach",
                              [F.New_Name (Context_Parameter_Name),
                               F.New_Name ("Parameters.Identifier")]));
                  end if;
               end if;
            end;
         elsif Subprogram.Is_Function and then not Returns_String then
            Declarations.Append
              (F.New_Object
                 ("Result",
                  F.New_Name (Server_Type_Of (Result)),
                  F.New_Call (Local (Subprogram), Arguments.To_Array),
                  Is_Constant => True));
         else
            Statements.Append
              (Call (Local (Subprogram), Arguments.To_Array));
            if Is_Release (Member) then
               --  The object is gone: delete its caps (Rose ADR 0010).
               Statements.Append
                 (Call (Server & "Remove_Instance",
                        [F.New_Name ("Server_Instance"),
                         F.New_Name ("Parameters.Identifier")]));
            end if;
         end if;

         --  The out records and a record result are encoded in the
         --  buffer before the reply. One that doesn't fit raises
         --  Constraint_Error, and so is an error reply.

         for Parameter of Subprogram.Parameters loop
            if Parameter.Mode /= Idle.Syntax.In_Mode
              and then Types.Resolve (Member.Owner, Parameter.Of_Type, User)
                         .Category = Record_Value
            then
               Statements.Append
                 (Call (To_String
                          (Types.Resolve
                             (Member.Owner, Parameter.Of_Type, User).Unit)
                        & ".Encode",
                        [F.New_Name (Name (Parameter)),
                         F.New_Name (Name (Parameter) & "_Buffer"),
                         F.New_Name (Name (Parameter) & "_Last")]));
            end if;
         end loop;

         if Returns_Record then
            Statements.Append
              (Call (To_String (Result.Unit) & ".Encode",
                     [F.New_Name ("Result"),
                      F.New_Name ("Result_Buffer"),
                      F.New_Name ("Result_Last")]));
         end if;

         Reply.Append
           (Call (System_Calls & "Initialize_Reply",
                  [Parameters, F.New_Name ("Parameters.Reply_Cap")]));

         for Parameter of Subprogram.Parameters loop
            if Parameter.Mode /= Idle.Syntax.In_Mode then
               declare
                  Info : constant Types.Type_Info :=
                    Types.Resolve (Member.Owner, Parameter.Of_Type, User);
               begin
                  case Info.Category is
                     when Word_Value | Double_Word_Value =>
                        Reply.Append
                          (Types.Send
                             (F, Info, "Parameters", Name (Parameter)));
                     when Capability_Value | Interface_Value =>
                        Reply.Append
                          (Call (System_Calls & "Send_Cap",
                                 [Parameters,
                                  F.New_Name
                                    (Name (Parameter)
                                     & (if User
                                          and then Info.Category
                                                   = Interface_Value
                                        then "." & Types.Cap_Function (Info)
                                        else ""))]));
                     when String_Value =>
                        if User then
                           Reply.Append
                             (Call ("Rose.Texts.Copy",
                                    [F.New_Name (Name (Parameter)),
                                     F.New_Name (Name (Parameter) & "_Buffer"),
                                     F.New_Name
                                       (Name (Parameter) & "_Last")]));
                        end if;
                        Reply.Append
                          (Call (System_Calls & "Send_Word",
                                 [Parameters,
                                  F.New_Name (Name (Parameter) & "_Last")]));
                     when Record_Value =>
                        Reply.Append
                          (Call (System_Calls & "Send_Word",
                                 [Parameters,
                                  F.New_Call
                                    ("Natural",
                                     [F.New_Name
                                        (Name (Parameter) & "_Last")])]));
                     when Storage_Value =>
                        null;
                     when Unknown =>
                        raise Program_Error;
                  end case;
               end;
            end if;
         end loop;

         if Subprogram.Is_Function then
            case Result.Category is
               when Word_Value | Double_Word_Value =>
                  Reply.Append
                    (Types.Send (F, Result, "Parameters", "Result"));
               when Capability_Value | Interface_Value =>
                  Reply.Append
                    (Call (System_Calls & "Send_Cap",
                           [Parameters,
                            F.New_Name
                              ("Result"
                               & (if User
                                    and then Result.Category = Interface_Value
                                  then "." & Types.Cap_Function (Result)
                                  else ""))]));
               when String_Value =>
                  Reply.Append
                    (Call (System_Calls & "Send_Word",
                           [Parameters, F.New_Name ("Last")]));
               when Record_Value =>
                  Reply.Append
                    (Call (System_Calls & "Send_Word",
                           [Parameters,
                            F.New_Call
                              ("Natural", [F.New_Name ("Result_Last")])]));
               when Storage_Value | Unknown =>
                  raise Program_Error;
            end case;
         end if;

         if Result_Call = null then
            for Statement of Reply.To_Array loop
               Statements.Append (Statement);
            end loop;
         else
            Statements.Append
              (F.New_Block
                 (Declarations =>
                    [F.New_Object
                       ("Result", F.New_Name (Result_Subtype (Result)),
                        Result_Call)],
                  Statements   => Reply.To_Array));
         end if;

         if User then
            --  An exception that the object's operation raises, or that
            --  comes from reading the arguments, is an error reply. A
            --  block's handlers don't cover its own declarations, which
            --  read the arguments, so the handler is on an outer block
            --  around the one that holds them (#73). The reply carries the
            --  exception's message as its reason, as much of it as fits
            --  (rose#2184). The kernel target is for programs that can't
            --  propagate exceptions, so it has no handler.

            Has_Handlers := True;
            Bodies.Add
              (Handle (Subprogram),
               F.New_Subprogram_Body
                 (Specification => Specification,
                  Declarations  => Received_Declarations,
                  Statements    =>
                    [F.New_Block
                       (Statements =>
                          [F.New_Block
                             (Declarations => Declarations.To_Array,
                              Statements   => Statements.To_Array)],
                        Handlers     =>
                          [F.New_Handler
                             (Delete_Received
                              & [Call (System_Calls & "Initialize_Reply",
                                       [Parameters,
                                        F.New_Name
                                          ("Parameters.Reply_Cap")]),
                                 Call (System_Calls & "Send_Error",
                                       [Parameters,
                                        F.New_Name
                                          ("Rose.Invocation"
                                           & ".Exception_Raised")]),
                                 Call (System_Calls & "Reasons.Send_Reason",
                                       [Parameters,
                                        F.New_Call
                                          ("Ada.Exceptions"
                                           & ".Exception_Message",
                                           [F.New_Name ("E")])])],
                              Choice => "E")])]));
         else
            Bodies.Add
              (Handle (Subprogram),
               F.New_Subprogram_Body
                 (Specification => Specification,
                  Declarations  => Declarations.To_Array,
                  Statements    => Statements.To_Array));
         end if;
      end Add_Handler;

      ----------------------
      -- Add_Handler_Type --
      ----------------------

      procedure Add_Handler_Type (Member : Idle.Hierarchy.Member) is
         Subprogram     : Idle.Syntax.Subprogram renames Member.Subprogram;
         Result         : constant Types.Type_Info :=
           (if Subprogram.Is_Function
            then Types.Resolve (Member.Owner, Subprogram.Result, User)
            else (others => <>));
         Returns_String : constant Boolean :=
           Subprogram.Is_Function
           and then Result.Category in Types.String_Value;

         function Mode
           (Parameter : Idle.Syntax.Parameter)
            return Syn.Parameter_Mode
         is (case Parameter.Mode is
                when Idle.Syntax.In_Mode     => Syn.In_Mode,
                when Idle.Syntax.Out_Mode    => Syn.Out_Mode,
                when Idle.Syntax.In_Out_Mode => Syn.In_Out_Mode);

         Parameters : Node_List;
      begin
         Parameters.Append
           (F.New_Parameter
              ("Id", F.New_Name ("Rose.Objects.Capability_Identifier")));
         for Parameter of Subprogram.Parameters loop
            declare
               Info : constant Types.Type_Info :=
                 Types.Resolve (Member.Owner, Parameter.Of_Type, User);
            begin
               Use_Type
                 (Info,
                  Decoded => Parameter.Mode /= Idle.Syntax.Out_Mode,
                  Sent    => Parameter.Mode /= Idle.Syntax.In_Mode);
               Parameters.Append
                 (F.New_Parameter
                    (Name (Parameter), F.New_Name (Server_Type_Of (Info)),
                     Mode (Parameter)));
               if Info.Category in Types.String_Value
                 and then Parameter.Mode not in Idle.Syntax.In_Mode
               then
                  Parameters.Append
                    (F.New_Parameter
                       (Name (Parameter) & "_Last", F.New_Name ("Natural"),
                        Syn.Out_Mode));
               end if;
            end;
         end loop;

         if Returns_String then
            Parameters.Append
              (F.New_Parameter
                 ("Result", F.New_Name ("String"), Syn.Out_Mode));
            Parameters.Append
              (F.New_Parameter
                 ("Last", F.New_Name ("Natural"), Syn.Out_Mode));
         end if;

         if Subprogram.Is_Function and then not Returns_String then
            Use_Type (Result);
            Public_Part.Append
              (F.New_Access_Function_Type
                 (Handler_Type (Subprogram),
                  F.New_Name (Server_Type_Of (Result)),
                  Parameters.To_Array));
         else
            Public_Part.Append
              (F.New_Access_Procedure_Type
                 (Handler_Type (Subprogram), Parameters.To_Array));
         end if;

         Objects.Append
           (F.New_Object
              (Local (Subprogram), F.New_Name (Handler_Type (Subprogram))));
         Objects.Append
           (F.New_Object
              (Cap_Object (Subprogram), F.New_Name (Capability_Name),
               F.New_Name ("Rose.Capabilities.Null_Capability")));
      end Add_Handler_Type;

      --------------
      -- Add_Owns --
      --------------

      --  For the kernel target: the server can give a function that
      --  says whether it still has the object of an identifier. The
      --  handler of an interface cap asks it before it makes the caps
      --  of the identifier, and replies Invalid_Object if not (see
      --  Add_Get_Interface). Without one, every identifier is served.

      procedure Add_Owns is
         Identifier : constant not null Syn.Node_Access :=
           F.New_Parameter
             ("Identifier",
              F.New_Name ("Rose.Objects.Capability_Identifier"));
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Set_Owns",
              [F.New_Parameter ("Owns", F.New_Name ("Owns_Function"))]);
      begin
         Spec_Context.Add ("Rose.Objects");
         Public_Part.Append
           (F.New_Access_Function_Type
              ("Owns_Function", F.New_Name ("Boolean"), [Identifier]));
         Public_Part.Append (Specification);
         Objects.Append
           (F.New_Object
              ("Local_Owns", F.New_Name ("Owns_Function"),
               F.New_Name ("null")));

         --  The server's Owns, if it has given one, for Rose.Server to
         --  dispatch by: when two interfaces share an endpoint, as those
         --  with a common ancestor do, a call goes to the handler whose
         --  server owns its identifier (Rose #1220). It reads Local_Owns
         --  when it is called, so Set_Owns can come after Attach.

         Objects.Append
           (F.New_Expression_Function
              (F.New_Function
                 ("Owns_Identifier", F.New_Name ("Boolean"),
                  [F.New_Parameter
                     ("Identifier",
                      F.New_Name ("Rose.Objects.Capability_Identifier"))]),
               F.New_Binary
                 (F.New_Binary
                    (F.New_Name ("Local_Owns"), "=", F.New_Name ("null")),
                  "or else",
                  F.New_Call
                    ("Local_Owns", [F.New_Name ("Identifier")]))));
         Bodies.Add
           ("Set_Owns",
            F.New_Subprogram_Body
              (Specification => Specification,
               Statements    =>
                 [F.New_Assignment
                    (F.New_Name ("Local_Owns"), F.New_Name ("Owns"))]));
      end Add_Owns;

      -----------------
      -- Add_Publish --
      -----------------

      --  Create the endpoints and register the handlers, then publish the
      --  interface cap.

      procedure Add_Publish is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Publish_Interface",
              [F.New_Parameter
                 ("Server_Context",
                  F.New_Name ("Rose.Server.Server_Context"),
                  Syn.In_Out_Mode)]
              & Handler_Parameters);
      begin
         Public_Part.Append (Specification);
         Objects.Append
           (F.New_Object
              ("Published_Cap", F.New_Name (Capability_Name),
               F.New_Name ("Rose.Capabilities.Null_Capability")));

         Bodies.Add
           ("Publish_Interface",
            F.New_Subprogram_Body
              (Specification => Specification,
               Statements    =>
                 Keep_Handlers
                 & [for Subprogram of Subprograms =>
                      F.New_Assignment
                        (F.New_Name (Cap_Object (Subprogram)),
                         F.New_Call
                           (Server & "Create_Endpoint",
                            [F.New_Name (Endpoint_Name (Subprogram))]))]
                 & [F.New_Assignment
                      (F.New_Name ("Published_Cap"),
                       F.New_Call (Server & "Create_Endpoint",
                                   [F.New_Name (Interface_Id)]))]
                 & Registrations
                 & [Call (Server & "Publish_Interface",
                          [F.New_Name ("Published_Cap")])]));
      end Add_Publish;

      -------------------------
      -- Add_Release_Support --
      -------------------------

      --  For the user target, when Item is a resource (Rose ADR 0010):
      --  Free_Slot finds a slot for Attach, and Detach frees the slot of
      --  an object that has been released. Detach rescinds the object's
      --  caps, so that no copy of them reaches whatever is attached in
      --  the slot next. Without the rescind cap, it retires the slot
      --  instead, so that it is not used again. It deletes and rescinds
      --  through Rose.System_Calls, which does nothing if the program
      --  has no cap to do it with. Once it has rescinded them, it frees
      --  the object's identifier in Rose.Server, unless the object was
      --  released through identifier 0, which leaves caps for its own
      --  identifier that it can't find (idle#84). Slot_Of finds the slot
      --  of an identifier. Both return the length of the table for none.
      --
      --  A public Detach takes an object, for a server that removes one
      --  itself, rather than when its client releases it: an object
      --  that it keeps for a bank's holder, when the bank is destroyed
      --  (Rose ADR 0014, rose#849). It does nothing to an object that is
      --  not attached.

      procedure Add_Release_Support is
         Identifier_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter
             ("Identifier",
              F.New_Name ("Rose.Objects.Capability_Identifier"));
         Table_Parameter : constant not null Syn.Node_Access :=
           F.New_Parameter ("Table", F.New_Name ("not null Table_Access"));
         Free_Slot : constant not null Syn.Node_Access :=
           F.New_Function
             ("Free_Slot", F.New_Name ("Natural"), [Table_Parameter]);
         Slot_Of   : constant not null Syn.Node_Access :=
           F.New_Function
             ("Slot_Of", F.New_Name ("Natural"),
              [Table_Parameter, Identifier_Parameter]);
         Detach    : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Detach",
              [F.New_Parameter
                 (Context_Parameter_Name,
                  F.New_Name ("Rose.Server.Server_Context")),
               Identifier_Parameter]);
         --  Detach is called once the handler has found the object, so
         --  the context has a table.
         Detach_Object : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Detach",
              [F.New_Parameter
                 (Context_Parameter_Name,
                  F.New_Name ("Rose.Server.Server_Context")),
               F.New_Parameter
                 ("Object",
                  F.New_Name
                    ("not null access " & Interface_Type & "'Class"))]);
         --  Public: Identifier_Of finds the object's identifier, which is
         --  0 if it is not attached, or the context has no table.
         Slot     : constant String := "Table.Attached (Slot)";
         Count    : constant not null Syn.Node_Access :=
           F.New_Call ("Natural", [F.New_Name ("Table.Attached.Length")]);
         Rescind  : constant not null Syn.Node_Access :=
           F.New_Name (System_Calls & "Rescind_Cap_Capability");
         Null_Cap : constant not null Syn.Node_Access :=
           F.New_Name ("Rose.Capabilities.Null_Capability");

         function Rescind_Instance (Endpoint : String)
           return not null Syn.Node_Access
         is (F.New_If
               (Condition =>
                  F.New_Call
                    (Server & "Has_Instance",
                     [F.New_Name (Instance_Name),
                      F.New_Name (Endpoint),
                      F.New_Name ("Identifier")]),
                Then_Part =>
                  [Call (System_Calls & "Rescind_Cap",
                         [F.New_Call
                            (Server & "Get_Instance_Cap",
                             [F.New_Name (Instance_Name),
                              F.New_Name (Endpoint),
                              F.New_Name ("Identifier")])])]));
         --  Rescind the cap of Endpoint for the object, if one was made.

         Rescinds : Node_List;

      begin
         Rescinds.Append
           (Call (System_Calls & "Rescind_Cap", [F.New_Name (Slot & ".Cap")]));
         for Subprogram of Subprograms loop
            Rescinds.Append (Rescind_Instance (Endpoint_Name (Subprogram)));
         end loop;
         for For_Interface of Interfaces loop
            Rescinds.Append (Rescind_Instance (Id (For_Interface)));
         end loop;
         Rescinds.Append
           (F.New_If
              (Condition =>
                 F.New_Binary
                   (F.New_Name ("Identifier"), "/=",
                    F.New_Integer_Literal (0)),
               Then_Part =>
                 [Call (Server & "Free_Identifier",
                        [F.New_Name ("Identifier")])]));

         Handler_Specs.Append (Free_Slot);
         Handler_Specs.Append (Slot_Of);
         Handler_Specs.Append (Detach);
         Public_Part.Append (Detach_Object);

         Bodies.Add
           ("Slot_Of",
            F.New_Subprogram_Body
              (Specification => Slot_Of,
               Declarations  =>
                 [F.New_Use ("Rose.Objects.Capability_Identifier",
                             Use_Type => True)],
               Statements    =>
                 [F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Identifier"), "=",
                          F.New_Integer_Literal (0)),
                     Then_Part =>
                       [F.New_Return (F.New_Integer_Literal (0))]),
                  F.New_If
                    (Condition =>
                       F.New_Call
                         ("Table.By_Identifier.Contains",
                          [F.New_Name ("Identifier")]),
                     Then_Part =>
                       [F.New_Return
                          (F.New_Call
                             ("Table.By_Identifier.Element",
                              [F.New_Name ("Identifier")]))]),
                  F.New_Return (Count)]));

         Bodies.Add
           ("Free_Slot",
            F.New_Subprogram_Body
              (Specification => Free_Slot,
               Declarations  =>
                 [F.New_Object
                    ("Index", F.New_Name ("Natural"),
                     F.New_Integer_Literal (0))],
               Statements    =>
                 [F.New_For_Of_Loop
                    ("Item", F.New_Name ("Table.Attached"),
                     [F.New_If
                        (Condition =>
                           F.New_Binary
                             (F.New_Binary
                                (F.New_Name ("Item.Object"), "=",
                                 F.New_Name ("null")),
                              "and then",
                              F.New_Unary
                                ("not", F.New_Name ("Item.Retired"))),
                         Then_Part => [F.New_Return (F.New_Name ("Index"))]),
                      F.New_Assignment
                        (F.New_Name ("Index"),
                         F.New_Binary
                           (F.New_Name ("Index"), "+",
                            F.New_Integer_Literal (1)))]),
                  F.New_Return (Count)]));

         --  Its key sorts it after the private Detach, which it calls.

         Bodies.Add
           ("Detach (Object)",
            F.New_Subprogram_Body
              (Specification => Detach_Object,
               Declarations  =>
                 [F.New_Use ("Rose.Objects.Capability_Identifier",
                             Use_Type => True),
                  F.New_Object
                    ("Identifier",
                     F.New_Name ("Rose.Objects.Capability_Identifier"),
                     F.New_Call
                       ("Identifier_Of",
                        [F.New_Name (Context_Parameter_Name),
                         F.New_Name ("Object")]),
                     Is_Constant => True)],
               Statements    =>
                 [F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name ("Identifier"), "/=",
                          F.New_Integer_Literal (0)),
                     Then_Part =>
                       [Call ("Detach",
                              [F.New_Name (Context_Parameter_Name),
                               F.New_Name ("Identifier")])])]));

         --  The maps forget the object before its slot is cleared.

         Bodies.Add
           ("Detach",
            F.New_Subprogram_Body
              (Specification => Detach,
               Declarations  =>
                 [F.New_Use ("Rose.Capabilities.Capability",
                             Use_Type => True),
                  F.New_Use ("Rose.Objects.Capability_Identifier",
                             Use_Type => True),
                  F.New_Object
                    ("Table", F.New_Name ("Table_Access"),
                     F.New_Call
                       ("Table_Of", [F.New_Name (Context_Parameter_Name)]),
                     Is_Constant => True),
                  F.New_Object
                    ("Slot", F.New_Name ("Natural"),
                     F.New_Call
                       ("Slot_Of",
                        [F.New_Name ("Table"),
                         F.New_Name ("Identifier")]),
                     Is_Constant => True)],
               Statements    =>
                 [F.New_If
                    (Condition =>
                       F.New_Binary (F.New_Name ("Slot"), ">=", Count),
                     Then_Part => [F.New_Return]),
                  F.New_If
                    (Condition => F.New_Binary (Rescind, "=", Null_Cap),
                     Then_Part =>
                       [F.New_Assignment
                          (F.New_Name (Slot & ".Retired"),
                           F.New_Name ("True"))],
                     Else_Part => Rescinds.To_Array),
                  Call (Server & "Remove_Instance",
                        [F.New_Name (Instance_Name),
                         F.New_Name ("Identifier")]),
                  Call (System_Calls & "Delete_Cap",
                        [F.New_Name (Slot & ".Cap")]),
                  F.New_If
                    (Condition =>
                       F.New_Binary
                         (F.New_Name (Slot & ".Object"), "/=",
                          F.New_Name ("null")),
                     Then_Part =>
                       [Call ("Table.By_Address.Exclude",
                              [F.New_Name (Slot & ".Object.all'Address")])]),
                  Call ("Table.By_Identifier.Exclude",
                        [F.New_Name (Slot & ".Identifier")]),
                  F.New_Assignment
                    (F.New_Name (Slot & ".Object"), F.New_Name ("null")),
                  F.New_Assignment (F.New_Name (Slot & ".Cap"), Null_Cap)]));
      end Add_Release_Support;

      ------------------------
      -- Add_Remove_Instance --
      ------------------------

      --  An instanced server makes caps for each object that a client
      --  asks for; Remove_Instance deletes them, when the object is gone.

      procedure Add_Remove_Instance is
         Specification : constant not null Syn.Node_Access :=
           F.New_Procedure
             ("Remove_Instance",
              [F.New_Parameter
                 ("Identifier",
                  F.New_Name ("Rose.Objects.Capability_Identifier"))]);
      begin
         Spec_Context.Add ("Rose.Objects");
         Public_Part.Append (Specification);
         Bodies.Add
           ("Remove_Instance",
            F.New_Subprogram_Body
              (Specification => Specification,
               Statements    =>
                 [Call (Server & "Remove_Instance",
                        [F.New_Name ("Server_Instance"),
                         F.New_Name ("Identifier")])]));
      end Add_Remove_Instance;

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

      ------------------------
      -- Handler_Parameters --
      ------------------------

      function Handler_Parameters return Syn.Node_Array is
      begin
         return [for Subprogram of Subprograms =>
                   F.New_Parameter
                     (Name (Subprogram),
                      F.New_Name (Handler_Type (Subprogram)))];
      end Handler_Parameters;

      -------------------
      -- Keep_Handlers --
      -------------------

      function Keep_Handlers return Syn.Node_Array is
      begin
         return [for Subprogram of Subprograms =>
                   F.New_Assignment
                     (F.New_Name (Local (Subprogram)),
                      F.New_Name (Name (Subprogram)))];
      end Keep_Handlers;

      -------------------------
      -- Member_Declarations --
      -------------------------

      function Member_Declarations return Syn.Node_Array is
         Item_Members : constant Idle.Hierarchy.Member_Vectors.Vector :=
           Idle.Hierarchy.Members (Item);

         function Registered (Id : Idle.Endpoints.Endpoint_Id) return Boolean;
         --  True if the server registers an endpoint with the id Id: that
         --  of a subprogram of Item, or for the user target, one of the
         --  other ids that Registrations registers a subprogram under.

         function Member_Name (Id : Idle.Endpoints.Endpoint_Id) return String;
         --  The constant that names Id in Item's package, or Id itself.

         -----------------
         -- Member_Name --
         -----------------

         function Member_Name (Id : Idle.Endpoints.Endpoint_Id) return String
         is
         begin
            for Member of Item_Members loop
               if Idle.Endpoints.Subprogram_Id
                    (Member.Owner, Member.Subprogram) = Id
               then
                  return Endpoint_Name (Member.Subprogram);
               end if;
            end loop;
            return Idle.Endpoints.Image (Id);
         end Member_Name;

         ----------------
         -- Registered --
         ----------------

         function Registered (Id : Idle.Endpoints.Endpoint_Id) return Boolean
         is
         begin
            for Member of Item_Members loop
               if Idle.Endpoints.Subprogram_Id
                    (Member.Owner, Member.Subprogram) = Id
               then
                  return True;
               end if;
               if User then
                  for Other of Member.Also_Declared_By loop
                     for Declared of Other.Subprograms loop
                        if Idle.Names.Key (To_String (Declared.Name))
                          = Idle.Names.Key
                              (To_String (Member.Subprogram.Name))
                          and then Idle.Endpoints.Subprogram_Id
                                     (Other, Declared) = Id
                        then
                           return True;
                        end if;
                     end loop;
                  end loop;
               end if;
            end loop;
            return False;
         end Registered;

         Result : Node_List;

      begin
         --  Each interface's set is its members with the ids its own
         --  package gives them, inherited ones included, which are the
         --  ids its clients bind. An interface with a member that the
         --  server registers under another id isn't declared: its clients
         --  get its caps by position, as before (ADR 0075, section 3).

         for For_Interface of Interfaces loop
            declare
               Names   : Unbounded_String;
               Count   : Natural := 0;
               Missing : Boolean := False;
            begin
               for Member of Idle.Hierarchy.Members (For_Interface) loop
                  declare
                     Id : constant Idle.Endpoints.Endpoint_Id :=
                       Idle.Endpoints.Subprogram_Id
                         (Member.Owner, Member.Subprogram);
                  begin
                     if Registered (Id) then
                        Names :=
                          Names
                          & (if Count = 0 then "" else "," & ASCII.LF & " ")
                          & Member_Name (Id);
                        Count := Count + 1;
                     else
                        Missing := True;
                     end if;
                  end;
               end loop;

               if not Missing then
                  Result.Append
                    (Call
                       (Server & "Declare_Members",
                        [F.New_Name (Id (For_Interface)),
                         F.New_Raw
                           (case Count is
                              when 0      => "(1 .. 0 => 0)",
                              when 1      =>
                                "(1 => " & To_String (Names) & ")",
                              when others =>
                                "(" & To_String (Names) & ")")]));
               end if;
            end;
         end loop;
         return Result.To_Array;
      end Member_Declarations;

      --------------
      -- Register --
      --------------

      function Register (Endpoint, Handler : String)
        return not null Syn.Node_Access
      is
      begin
         --  A handler serves only its own package's objects, so that
         --  packages whose interfaces share an ancestor can share its
         --  endpoints (idle#84). A user-target handler and its Owns are
         --  given the context, to find them in (idle#108); a kernel-target
         --  handler's Owns is the server's, if it has given one (Rose
         --  #1220).

         return Call (Server
                      & (if User
                         then "Register_Context_Handler"
                         else "Register_Handler"),
                      [F.New_Name ("Server_Context"),
                       F.New_Name (Endpoint),
                       F.New_Attribute (F.New_Name (Handler), "Access"),
                       F.New_Attribute
                         (F.New_Name
                            (if User then "Owns" else "Owns_Identifier"),
                          "Access")]);
      end Register;

      -------------------
      -- Registrations --
      -------------------

      function Registrations return Syn.Node_Array is
         Extra : Node_List;
      begin
         --  A subprogram that more than one interface declares has the id
         --  of its first declaration, and is handled under the ids of the
         --  others too.

         for Member of Idle.Hierarchy.Members (Item) loop
            for Other of Member.Also_Declared_By loop
               for Declared of Other.Subprograms loop
                  if Idle.Names.Key (To_String (Declared.Name))
                    = Idle.Names.Key (To_String (Member.Subprogram.Name))
                  then
                     Extra.Append
                       (Register
                          (Idle.Endpoints.Image
                             (Idle.Endpoints.Subprogram_Id (Other, Declared)),
                           Handle (Member.Subprogram)));
                  end if;
               end loop;
            end loop;
         end loop;

         return [for For_Interface of Interfaces =>
                   Register (Id (For_Interface),
                             Get_Interface (For_Interface))]
           & [for Subprogram of Subprograms =>
                Register (Endpoint_Name (Subprogram), Handle (Subprogram))]
           & Extra.To_Array;
      end Registrations;

      --------------------
      -- Result_Subtype --
      --------------------

      function Result_Subtype (Info : Types.Type_Info) return String is
         Name   : constant String :=
           Idle.Names.Simple_Name (To_String (Info.Interface_Name))
           & "_Object_Class";
         Target : constant String := Types.Object_Class (Info);
         Dot    : constant Natural :=
           Ada.Strings.Fixed.Index
             (Target, ".", Going => Ada.Strings.Backward);
         --  The declaration is raw text, which Syn can't break, so a
         --  type that doesn't fit after the indent breaks here, before
         --  its last selector, as Syn breaks a name.
      begin
         if not Result_Types.Contains (Name) then
            Result_Types.Add (Name);
            Objects.Append
              (F.New_Raw
                 ("subtype " & Name & " is" & ASCII.LF & "  "
                  & (if 6 + Target'Length + 1 <= 79 or else Dot = 0
                     then Target
                     else Target (Target'First .. Dot - 1) & ASCII.LF
                          & "    " & Target (Dot .. Target'Last))
                  & ";"));
         end if;
         return Name;
      end Result_Subtype;

      --------------
      -- Use_Type --
      --------------

      procedure Use_Type
        (Info      : Types.Type_Info;
         Is_Result : Boolean := False;
         Decoded   : Boolean := False;
         Sent      : Boolean := True)
      is
         Unit : constant String :=
           (if Info.Category not in Types.Interface_Value
            then To_String (Info.Unit)
            elsif not User then "Rose.Capabilities"
            elsif Is_Result then Types.Object_Unit (Info)
            else To_String (Info.Unit));
      begin
         if Unit /= "" and then Unit /= "Rose.Interfaces." & Ada_Name then
            if not User then
               Spec_Context.Add (Unit);
            elsif not Spec_Context.Contains (Unit) then
               Body_Context.Add (Unit);
            end if;
         end if;
         if Types.Uses_Words_Unit (Info, Decoded, Sent) then
            Uses_Words := True;
         end if;
         if Types.Compares_Words (Info, Decoded) then
            Compares_Words := True;
         end if;
      end Use_Type;

   begin
      Spec_Context.Add ("Rose.Capabilities");
      Spec_Context.Add ("Rose.Server");
      if User then
         --  For Cap_Of.
         Spec_Context.Add ("Rose.Objects");
      end if;

      if not User then
         Objects.Append
           (F.New_Object
              ("Server_Instance",
               F.New_Name ("Rose.Server.Server_Instance")));
      end if;

      if User then
         Add_Attached_Objects;
         for Member of Idle.Hierarchy.Members (Item) loop
            for Parameter of Member.Subprogram.Parameters loop
               Use_Type
                 (Types.Resolve (Member.Owner, Parameter.Of_Type, User),
                  Decoded => Parameter.Mode /= Idle.Syntax.Out_Mode,
                  Sent    => Parameter.Mode /= Idle.Syntax.In_Mode);
            end loop;
            if Member.Subprogram.Is_Function then
               Use_Type
                 (Types.Resolve (Member.Owner, Member.Subprogram.Result, User),
                  Is_Result => True);
            end if;
            if Uses_Text (Member) then
               Body_Context.Add ("Rose.Texts");
            end if;
         end loop;
      else
         for Member of Idle.Hierarchy.Members (Item) loop
            Add_Handler_Type (Member);
         end loop;
         Add_Attach;
         Add_Publish;
         Add_Getters;
         Add_Owns;
         Add_Remove_Instance;
      end if;

      for For_Interface of Interfaces loop
         Add_Get_Interface (For_Interface);
      end loop;
      for Member of Idle.Hierarchy.Members (Item) loop
         Add_Handler (Member);
      end loop;

      Body_Context.Add ("Rose.Invocation");
      Body_Context.Add ("Rose.System_Calls");
      if User then
         --  For the table of attached objects, and Cap_Of.
         Body_Context.Add ("Ada.Containers.Ordered_Maps");
         Body_Context.Add ("Ada.Containers.Vectors");
         Body_Context.Add ("Rose.Interfaces.Objects");
         Body_Context.Add ("System");
         if Has_Handlers then
            Body_Context.Add ("Ada.Exceptions");
            Body_Context.Add ("Rose.System_Calls.Reasons");
         end if;
      end if;
      if Uses_Words and then not Spec_Context.Contains ("Rose.Words") then
         Body_Context.Add ("Rose.Words");
      end if;

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Spec_Context.To_Array (F),
            Item    =>
              F.New_Package
                (Name        => Package_Name,
                 Public_Part => Public_Part.To_Array)),
         Output_Directory);

      Syn.Units.Write
        (F.New_Compilation_Unit
           (Context => Body_Context.To_Array (F),
            Item    =>
              F.New_Package_Body
                (Name         => Package_Name,
                 Declarations =>
                   (if Compares_Words
                    then [F.New_Use ("Rose.Words.Word_32", Use_Type => True)]
                    else Syn.No_Nodes)
                   & Objects.To_Array
                   & Handler_Specs.To_Array
                   & Bodies.To_Array)),
         Output_Directory);
   end Generate;

end Idle.Targets.Kernel.Server;
