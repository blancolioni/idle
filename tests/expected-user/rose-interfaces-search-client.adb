with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;
with System.Storage_Elements;

package body Rose.Interfaces.Search.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Search_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Search_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Get);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Search_Client
   is (Search_Client'(Interface_Cap => Cap, others => <>));

   ---------
   -- Get --
   ---------

   overriding function Get
     (Item  : in out Search_Client;
      Index : Natural)
      return Rose.Interfaces.Search.Grep_Match
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Get);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Buffer (Params);
      if Item.Get = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Search.Get";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Search.Get",
              Params);
      end if;
      declare
         Received : System.Storage_Elements.Storage_Array
           (1 .. System.Storage_Elements.Storage_Count
              (Natural (Rose.System_Calls.Get_Word_32 (Params, 0))));
      begin
         Rose.System_Calls.Copy_Received_Buffer
           (Received'Length,
            Received'Address);
         return Rose.Interfaces.Search.Decode (Received);
      end;
   end Get;

   -----------------
   -- Get_Get_Cap --
   -----------------

   function Get_Get_Cap
     (Item : in out Search_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Get;
   end Get_Get_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Search_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------------------
   -- Has_Get_Operation --
   -----------------------

   function Has_Get_Operation (Item : in out Search_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Get,
         Rose.Capabilities.Null_Capability);
   end Has_Get_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Search_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (1 => Get_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 1),
         Caps (1 .. 1),
         Bind_Error);
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Search.Open";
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
                  raise Rose.Interfaces.Objects.Interrupted with "Search.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Search.Open",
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
      Item.Get := Caps (Get_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Search_Client;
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
     (Client : out Search_Client;
      Get    : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Get := Get;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ----------------
   -- Search_Cap --
   ----------------

   overriding function Search_Cap
     (Item : in out Search_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

end Rose.Interfaces.Search.Client;
