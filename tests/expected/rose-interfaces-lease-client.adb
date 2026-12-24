with Rose.System_Calls;

package body Rose.Interfaces.Lease.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Badge --
   -----------

   function Badge (Item : Lease_Client) return Rose.Capabilities.Capability is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Badge);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Badge = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.Invocation.Sent_Cap (Params, 0);
   end Badge;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Lease_Client) is
   begin
      if Client.Is_Open then
         Release (Client);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Badge);
      Rose.System_Calls.Delete_Cap (Client.Increment);
      Rose.System_Calls.Delete_Cap (Client.Value);
      Rose.System_Calls.Delete_Cap (Client.Release);
      Rose.System_Calls.Delete_Cap (Client.Remaining);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ------------
   -- Forget --
   ------------

   procedure Forget (Client : in out Lease_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Badge);
      Rose.System_Calls.Delete_Cap (Client.Increment);
      Rose.System_Calls.Delete_Cap (Client.Value);
      Rose.System_Calls.Delete_Cap (Client.Release);
      Rose.System_Calls.Delete_Cap (Client.Remaining);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Forget;

   -------------------
   -- Get_Badge_Cap --
   -------------------

   function Get_Badge_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Badge);

   -----------------------
   -- Get_Increment_Cap --
   -----------------------

   function Get_Increment_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Increment);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   ---------------------
   -- Get_Release_Cap --
   ---------------------

   function Get_Release_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Release);

   -----------------------
   -- Get_Remaining_Cap --
   -----------------------

   function Get_Remaining_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Remaining);

   -------------------
   -- Get_Value_Cap --
   -------------------

   function Get_Value_Cap
     (Item : Lease_Client)
      return Rose.Capabilities.Capability
   is (Item.Value);

   -------------------------
   -- Has_Badge_Operation --
   -------------------------

   function Has_Badge_Operation
     (Item : Lease_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Badge, Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   -----------------------------
   -- Has_Increment_Operation --
   -----------------------------

   function Has_Increment_Operation
     (Item : Lease_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Increment,
      Rose.Capabilities.Null_Capability));

   ---------------------------
   -- Has_Release_Operation --
   ---------------------------

   function Has_Release_Operation
     (Item : Lease_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Release,
      Rose.Capabilities.Null_Capability));

   -----------------------------
   -- Has_Remaining_Operation --
   -----------------------------

   function Has_Remaining_Operation
     (Item : Lease_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Remaining,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Value_Operation --
   -------------------------

   function Has_Value_Operation
     (Item : Lease_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Value, Rose.Capabilities.Null_Capability));

   ---------------
   -- Increment --
   ---------------

   procedure Increment (Item : Lease_Client; By : Rose.Words.Word) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Increment);
      Rose.System_Calls.Send_Word (Params, By);
      if Item.Increment = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Increment;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Lease_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Badge_Endpoint,
         Increment_Endpoint,
         Value_Endpoint,
         Release_Endpoint,
         Remaining_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error = Rose.Invocation.OK then
         Rose.System_Calls.Bind
           (Interface_Cap,
            Bind_Ids (5 .. 5),
            Caps (5 .. 5),
            Bind_Error);
      end if;
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         Last_Error := Bind_Error;
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if Last_Error = Rose.Invocation.OK
              and then (First > Index
                or else Index - First >= Rose.Invocation.Max_Capabilities)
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
               if Params.Control.Flags (Rose.Invocation.Error) then
                  Last_Error := Params.Control.Error;
               end if;
            end if;
            if Last_Error = Rose.Invocation.OK then
               Cap :=
                 Rose.Invocation.Sent_Cap
                   (Params,
                    Rose.Invocation.Capability_Index (Index - First));
            end if;
            Index := Index + 1;
         end loop;
      end if;
      Client.Badge := Caps (Badge_Index + 1);
      Client.Increment := Caps (Increment_Index + 1);
      Client.Value := Caps (Value_Index + 1);
      Client.Release := Caps (Release_Index + 1);
      Client.Remaining := Caps (Remaining_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client    : out Lease_Client;
      Badge     : Rose.Capabilities.Capability;
      Increment : Rose.Capabilities.Capability;
      Value     : Rose.Capabilities.Capability;
      Release   : Rose.Capabilities.Capability;
      Remaining : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Badge := Badge;
      Client.Increment := Increment;
      Client.Value := Value;
      Client.Release := Release;
      Client.Remaining := Remaining;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -------------
   -- Release --
   -------------

   procedure Release (Item : Lease_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Release);
      if Item.Release = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Release;

   ---------------
   -- Remaining --
   ---------------

   function Remaining (Item : Lease_Client) return Rose.Words.Word is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Remaining);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Remaining = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.System_Calls.Get_Word (Params, 0);
   end Remaining;

   -----------
   -- Value --
   -----------

   function Value (Item : Lease_Client) return Rose.Words.Word is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Value);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Value = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.System_Calls.Get_Word (Params, 0);
   end Value;

end Rose.Interfaces.Lease.Client;
