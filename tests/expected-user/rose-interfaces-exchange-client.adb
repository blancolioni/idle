with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Exchange.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Exchange_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Exchange_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Create_Endpoint);
         Rose.System_Calls.Delete_Cap (Client.Split);
         Rose.System_Calls.Delete_Cap (Client.Rename);
         Rose.System_Calls.Delete_Cap (Client.Partner);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------------
   -- Create_Endpoint --
   ---------------------

   overriding procedure Create_Endpoint
     (Item    : in out Exchange_Client;
      Id      : Rose.Words.Word_64;
      Receive : out Rose.Capabilities.Capability;
      Send    : out Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Create_Endpoint);
      Rose.System_Calls.Send_Word (Params, Id);
      Rose.System_Calls.Receive_Caps (Params, 2);
      if Item.Create_Endpoint = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted
           with "Exchange.Create_Endpoint";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Exchange.Create_Endpoint",
              Params);
      end if;
      Receive := Rose.Invocation.Sent_Cap (Params, 0);
      Send := Rose.Invocation.Sent_Cap (Params, 1);
   end Create_Endpoint;

   ------------------
   -- Exchange_Cap --
   ------------------

   overriding function Exchange_Cap
     (Item : in out Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Exchange_Client
   is (Exchange_Client'(Interface_Cap => Cap, others => <>));

   -----------------------------
   -- Get_Create_Endpoint_Cap --
   -----------------------------

   function Get_Create_Endpoint_Cap
     (Item : in out Exchange_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Create_Endpoint;
   end Get_Create_Endpoint_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ---------------------
   -- Get_Partner_Cap --
   ---------------------

   function Get_Partner_Cap
     (Item : in out Exchange_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Partner;
   end Get_Partner_Cap;

   --------------------
   -- Get_Rename_Cap --
   --------------------

   function Get_Rename_Cap
     (Item : in out Exchange_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Rename;
   end Get_Rename_Cap;

   -------------------
   -- Get_Split_Cap --
   -------------------

   function Get_Split_Cap
     (Item : in out Exchange_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Split;
   end Get_Split_Cap;

   -----------------------------------
   -- Has_Create_Endpoint_Operation --
   -----------------------------------

   function Has_Create_Endpoint_Operation
     (Item : in out Exchange_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Create_Endpoint,
         Rose.Capabilities.Null_Capability);
   end Has_Create_Endpoint_Operation;

   ---------------------------
   -- Has_Partner_Operation --
   ---------------------------

   function Has_Partner_Operation
     (Item : in out Exchange_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Partner,
         Rose.Capabilities.Null_Capability);
   end Has_Partner_Operation;

   --------------------------
   -- Has_Rename_Operation --
   --------------------------

   function Has_Rename_Operation
     (Item : in out Exchange_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Rename,
         Rose.Capabilities.Null_Capability);
   end Has_Rename_Operation;

   -------------------------
   -- Has_Split_Operation --
   -------------------------

   function Has_Split_Operation
     (Item : in out Exchange_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Split,
         Rose.Capabilities.Null_Capability);
   end Has_Split_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Exchange_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Create_Endpoint_Endpoint,
         Split_Endpoint,
         Rename_Endpoint,
         Partner_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Exchange.Open";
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
                  raise Rose.Interfaces.Objects.Interrupted
                    with "Exchange.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Exchange.Open",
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
      Item.Create_Endpoint := Caps (Create_Endpoint_Index + 1);
      Item.Split := Caps (Split_Index + 1);
      Item.Rename := Caps (Rename_Index + 1);
      Item.Partner := Caps (Partner_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Exchange_Client;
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
     (Client          : out Exchange_Client;
      Create_Endpoint : Rose.Capabilities.Capability;
      Split           : Rose.Capabilities.Capability;
      Rename          : Rose.Capabilities.Capability;
      Partner         : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Create_Endpoint := Create_Endpoint;
      Client.Split := Split;
      Client.Rename := Rename;
      Client.Partner := Partner;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -------------
   -- Partner --
   -------------

   overriding procedure Partner
     (Item  : in out Exchange_Client;
      Other : in out Exchange_Client;
      Label : out Rose.Texts.Text)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Partner);
      Rose.System_Calls.Receive_Buffer (Params, Rose.Texts.Max_Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Partner = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Exchange.Partner";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Exchange.Partner",
              Params);
      end if;
      Open (Other, Rose.Invocation.Sent_Cap (Params, 0));
      declare
         Received      : String (1 .. Rose.Texts.Max_Length);
         Received_Last : Natural;
      begin
         Rose.System_Calls.Copy_Text
           (Params,
            Natural (Rose.System_Calls.Get_Word_32 (Params, 0)),
            Received,
            Received_Last);
         Label := Rose.Texts.To_Text (Received (1 .. Received_Last));
      end;
   end Partner;

   ------------
   -- Rename --
   ------------

   overriding procedure Rename
     (Item : in out Exchange_Client;
      Cap  : in out Rose.Capabilities.Capability;
      Name : in out Rose.Texts.Text)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Rename);
      Rose.System_Calls.Send_Cap (Params, Cap);
      Rose.System_Calls.Send_Text (Params, Rose.Texts.To_String (Name));
      Params.Control.Flags (Rose.Invocation.Writable_Buffer) := True;
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Rename = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Exchange.Rename";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Exchange.Rename",
              Params);
      end if;
      Cap := Rose.Invocation.Sent_Cap (Params, 0);
      declare
         Received      : String (1 .. Rose.Texts.Max_Length);
         Received_Last : Natural;
      begin
         Rose.System_Calls.Copy_Text
           (Params,
            Natural (Rose.System_Calls.Get_Word_32 (Params, 0)),
            Received,
            Received_Last);
         Name := Rose.Texts.To_Text (Received (1 .. Received_Last));
      end;
   end Rename;

   -----------
   -- Split --
   -----------

   overriding function Split
     (Item  : in out Exchange_Client;
      Whole : Rose.Capabilities.Capability;
      Part  : out Rose.Capabilities.Capability)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Split);
      Rose.System_Calls.Send_Cap (Params, Whole);
      Rose.System_Calls.Receive_Caps (Params, 2);
      if Item.Split = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Exchange.Split";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Exchange.Split",
              Params);
      end if;
      Part := Rose.Invocation.Sent_Cap (Params, 0);
      return Rose.Invocation.Sent_Cap (Params, 1);
   end Split;

end Rose.Interfaces.Exchange.Client;
