with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Cap_Set.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Cap_Set_Client);

   ------------
   -- Append --
   ------------

   overriding procedure Append
     (Item : in out Cap_Set_Client;
      Cap  : Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Append);
      Rose.System_Calls.Send_Cap (Params, Cap);
      Rose.System_Calls.Invoke_Capability (Params);
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Cap_Set.Append";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error with "Cap_Set.Append";
      end if;
   end Append;

   -----------------
   -- Cap_Set_Cap --
   -----------------

   overriding function Cap_Set_Cap
     (Item : in out Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Cap_Set_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Append);
         Rose.System_Calls.Delete_Cap (Client.Get_Cap);
         Rose.System_Calls.Delete_Cap (Client.Length);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Cap_Set_Client
   is (Cap_Set_Client'(Interface_Cap => Cap, others => <>));

   --------------------
   -- Get_Append_Cap --
   --------------------

   function Get_Append_Cap
     (Item : in out Cap_Set_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Append;
   end Get_Append_Cap;

   -------------
   -- Get_Cap --
   -------------

   overriding function Get_Cap
     (Item  : in out Cap_Set_Client;
      Index : Positive)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Get_Cap);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Caps (Params, 1);
      Rose.System_Calls.Invoke_Capability (Params);
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Cap_Set.Get_Cap";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error with "Cap_Set.Get_Cap";
      end if;
      return Rose.Invocation.Sent_Cap (Params, 0);
   end Get_Cap;

   ---------------------
   -- Get_Get_Cap_Cap --
   ---------------------

   function Get_Get_Cap_Cap
     (Item : in out Cap_Set_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Get_Cap;
   end Get_Get_Cap_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Cap_Set_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Length_Cap --
   --------------------

   function Get_Length_Cap
     (Item : in out Cap_Set_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Length;
   end Get_Length_Cap;

   ------------
   -- Length --
   ------------

   overriding function Length (Item : in out Cap_Set_Client) return Natural is
      Params : aliased Rose.Invocation.Invocation_Record;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Invoke_Capability (Params);
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Cap_Set.Length";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error with "Cap_Set.Length";
      end if;
      return Natural (Rose.System_Calls.Get_Word_32 (Params, 0));
   end Length;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Cap_Set_Client) is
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
               raise Rose.Interfaces.Objects.Interrupted with "Cap_Set.Open";
            end if;
            if Params.Control.Flags (Rose.Invocation.Error) then
               raise Rose.Interfaces.Objects.Invocation_Error
                 with "Cap_Set.Open";
            end if;
         end if;
         Cap :=
           Rose.Invocation.Sent_Cap
             (Params,
              Rose.Invocation.Capability_Index (Index - First));
         Index := Index + 1;
      end loop;
      Item.Append := Caps (Append_Index + 1);
      Item.Get_Cap := Caps (Get_Cap_Index + 1);
      Item.Length := Caps (Length_Index + 1);
      Item.Is_Open := True;
   end Load;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Cap_Set_Client;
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
     (Client  : out Cap_Set_Client;
      Append  : Rose.Capabilities.Capability;
      Get_Cap : Rose.Capabilities.Capability;
      Length  : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Append := Append;
      Client.Get_Cap := Get_Cap;
      Client.Length := Length;
      Client.Is_Open := True;
   end Open_Cap_Set;

end Rose.Interfaces.Cap_Set.Client;
