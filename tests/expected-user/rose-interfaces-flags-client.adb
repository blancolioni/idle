with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Flags.Client is

   use type Rose.Words.Word_32;

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Flags_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Flags_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Is_Set);
         Rose.System_Calls.Delete_Cap (Client.Query);
         Rose.System_Calls.Delete_Cap (Client.Toggle);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------
   -- Flags_Cap --
   ---------------

   overriding function Flags_Cap
     (Item : in out Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Flags_Client
   is (Flags_Client'(Interface_Cap => Cap, others => <>));

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Flags_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Is_Set_Cap --
   --------------------

   function Get_Is_Set_Cap
     (Item : in out Flags_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Is_Set;
   end Get_Is_Set_Cap;

   -------------------
   -- Get_Query_Cap --
   -------------------

   function Get_Query_Cap
     (Item : in out Flags_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Query;
   end Get_Query_Cap;

   --------------------
   -- Get_Toggle_Cap --
   --------------------

   function Get_Toggle_Cap
     (Item : in out Flags_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Toggle;
   end Get_Toggle_Cap;

   --------------------------
   -- Has_Is_Set_Operation --
   --------------------------

   function Has_Is_Set_Operation (Item : in out Flags_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Is_Set,
         Rose.Capabilities.Null_Capability);
   end Has_Is_Set_Operation;

   -------------------------
   -- Has_Query_Operation --
   -------------------------

   function Has_Query_Operation (Item : in out Flags_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Query,
         Rose.Capabilities.Null_Capability);
   end Has_Query_Operation;

   --------------------------
   -- Has_Toggle_Operation --
   --------------------------

   function Has_Toggle_Operation (Item : in out Flags_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Toggle,
         Rose.Capabilities.Null_Capability);
   end Has_Toggle_Operation;

   ------------
   -- Is_Set --
   ------------

   overriding function Is_Set
     (Item    : in out Flags_Client;
      Name    : String;
      Default : Boolean)
      return Boolean
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Is_Set);
      Rose.System_Calls.Send_Text (Params, Name);
      Rose.System_Calls.Send_Word (Params, Natural (Boolean'Pos (Default)));
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Is_Set = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Flags.Is_Set";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Flags.Is_Set",
              Params);
      end if;
      return Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
   end Is_Set;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Flags_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Is_Set_Endpoint,
         Query_Endpoint,
         Toggle_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 3),
         Caps (1 .. 3),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Flags.Open";
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if First > Index
              or else Index - First >= Rose.Invocation.Max_Capabilities
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
               Rose.System_Calls.Send_Word (Params, Natural (0));
               Rose.System_Calls.Send_Word (Params, First);
               Rose.System_Calls.Send_Word
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Receive_Caps
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Invoke_Capability (Params);
               if Params.Control.Flags (Rose.Invocation.Error)
                 and then Params.Control.Error = Rose.Invocation.Interrupted
               then
                  raise Rose.Interfaces.Objects.Interrupted with "Flags.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Flags.Open",
                       Params);
               end if;
            end if;
            Cap :=
              Rose.Invocation.Sent_Cap
                (Params,
                 Rose.Invocation.Capability_Index (Index - First));
            Index := Index + 1;
         end loop;
      end if;
      Item.Is_Set := Caps (Is_Set_Index + 1);
      Item.Query := Caps (Query_Index + 1);
      Item.Toggle := Caps (Toggle_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Flags_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Flags_Client;
      Is_Set : Rose.Capabilities.Capability;
      Query  : Rose.Capabilities.Capability;
      Toggle : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Is_Set := Is_Set;
      Client.Query := Query;
      Client.Toggle := Toggle;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------
   -- Query --
   -----------

   overriding procedure Query
     (Item    : in out Flags_Client;
      Index   : Rose.Words.Word;
      Trusted : out Boolean;
      Count   : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Query);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 2);
      if Item.Query = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Flags.Query";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Flags.Query",
              Params);
      end if;
      Trusted := Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
      Count := Natural (Rose.System_Calls.Get_Word (Params, 1));
   end Query;

   ------------
   -- Toggle --
   ------------

   overriding procedure Toggle
     (Item  : in out Flags_Client;
      Value : in out Boolean)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Toggle);
      Rose.System_Calls.Send_Word (Params, Natural (Boolean'Pos (Value)));
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Toggle = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Flags.Toggle";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Flags.Toggle",
              Params);
      end if;
      Value := Rose.System_Calls.Get_Word_32 (Params, 0) /= 0;
   end Toggle;

end Rose.Interfaces.Flags.Client;
