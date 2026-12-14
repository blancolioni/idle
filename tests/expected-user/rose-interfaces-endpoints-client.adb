with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.Words;

package body Rose.Interfaces.Endpoints.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Endpoints_Client);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Endpoints_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Find);
         Rose.System_Calls.Delete_Cap (Client.Forget);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -------------------
   -- Endpoints_Cap --
   -------------------

   overriding function Endpoints_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ----------
   -- Find --
   ----------

   overriding function Find
     (Item : in out Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Find);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Kind));
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Invoke_Capability (Params);
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Endpoints.Find";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error with "Endpoints.Find";
      end if;
      return Natural (Rose.System_Calls.Get_Word_32 (Params, 0));
   end Find;

   ------------
   -- Forget --
   ------------

   overriding procedure Forget
     (Item : in out Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Forget);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Kind));
      Rose.System_Calls.Invoke_Capability (Params);
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Endpoints.Forget";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with "Endpoints.Forget";
      end if;
   end Forget;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Endpoints_Client
   is (Endpoints_Client'(Interface_Cap => Cap, others => <>));

   ------------------
   -- Get_Find_Cap --
   ------------------

   function Get_Find_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Find;
   end Get_Find_Cap;

   --------------------
   -- Get_Forget_Cap --
   --------------------

   function Get_Forget_Cap
     (Item : in out Endpoints_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Forget;
   end Get_Forget_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Endpoints_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      Caps   : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index  : Natural := 0;
      First  : Natural := Natural'Last;
   begin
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
               raise Rose.Interfaces.Objects.Interrupted with "Endpoints.Open";
            end if;
            if Params.Control.Flags (Rose.Invocation.Error) then
               raise Rose.Interfaces.Objects.Invocation_Error
                 with "Endpoints.Open";
            end if;
         end if;
         Cap :=
           Rose.Invocation.Sent_Cap
             (Params,
              Rose.Invocation.Capability_Index (Index - First));
         Index := Index + 1;
      end loop;
      Item.Find := Caps (Find_Index + 1);
      Item.Forget := Caps (Forget_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Endpoints_Client;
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
     (Client : out Endpoints_Client;
      Find   : Rose.Capabilities.Capability;
      Forget : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Find := Find;
      Client.Forget := Forget;
      Client.Is_Open := True;
   end Open_Cap_Set;

end Rose.Interfaces.Endpoints.Client;
