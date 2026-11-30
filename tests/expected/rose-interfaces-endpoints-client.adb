with Rose.System_Calls;
with Rose.Words;

package body Rose.Interfaces.Endpoints.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Endpoints_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Find);
      Rose.System_Calls.Delete_Cap (Client.Forget);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ----------
   -- Find --
   ----------

   function Find
     (Item : Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
      return Natural
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Find);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Kind));
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Invoke_Capability (Params);
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Natural (Rose.System_Calls.Get_Word_32 (Params, 0));
   end Find;

   ------------
   -- Forget --
   ------------

   procedure Forget
     (Item : Endpoints_Client;
      Kind : Rose.Objects.Endpoint_Id)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Forget);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Kind));
      Rose.System_Calls.Invoke_Capability (Params);
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Forget;

   ------------------
   -- Get_Find_Cap --
   ------------------

   function Get_Find_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability
   is (Item.Find);

   --------------------
   -- Get_Forget_Cap --
   --------------------

   function Get_Forget_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability
   is (Item.Forget);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Endpoints_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Endpoints_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      Caps   : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index  : Natural := 0;
      First  : Natural := Natural'Last;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      for Cap of Caps loop
         if First > Index
           or else Index - First >= Rose.Invocation.Max_Capabilities
         then
            First := Index;
            Rose.System_Calls.Initialize_Send (Params, Interface_Cap);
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
         end if;
         Cap :=
           Rose.Invocation.Sent_Cap
             (Params,
              Rose.Invocation.Capability_Index (Index - First));
         Index := Index + 1;
      end loop;
      Client.Find := Caps (Find_Index + 1);
      Client.Forget := Caps (Forget_Index + 1);
      Client.Is_Open := True;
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
