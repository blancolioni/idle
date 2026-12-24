with Rose.System_Calls;

package body Rose.Interfaces.Gauge.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Badge --
   -----------

   function Badge (Item : Gauge_Client) return Rose.Capabilities.Capability is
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

   procedure Close (Client : in out Gauge_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Badge);
      Rose.System_Calls.Delete_Cap (Client.Increment);
      Rose.System_Calls.Delete_Cap (Client.Value);
      Rose.System_Calls.Delete_Cap (Client.Set_Label);
      Rose.System_Calls.Delete_Cap (Client.Reset);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -------------------
   -- Get_Badge_Cap --
   -------------------

   function Get_Badge_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Badge);

   -----------------------
   -- Get_Increment_Cap --
   -----------------------

   function Get_Increment_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Increment);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -------------------
   -- Get_Reset_Cap --
   -------------------

   function Get_Reset_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Reset);

   -----------------------
   -- Get_Set_Label_Cap --
   -----------------------

   function Get_Set_Label_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Set_Label);

   -------------------
   -- Get_Value_Cap --
   -------------------

   function Get_Value_Cap
     (Item : Gauge_Client)
      return Rose.Capabilities.Capability
   is (Item.Value);

   -------------------------
   -- Has_Badge_Operation --
   -------------------------

   function Has_Badge_Operation
     (Item : Gauge_Client)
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
     (Item : Gauge_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Increment,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Reset_Operation --
   -------------------------

   function Has_Reset_Operation
     (Item : Gauge_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Reset, Rose.Capabilities.Null_Capability));

   -----------------------------
   -- Has_Set_Label_Operation --
   -----------------------------

   function Has_Set_Label_Operation
     (Item : Gauge_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Set_Label,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Value_Operation --
   -------------------------

   function Has_Value_Operation
     (Item : Gauge_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Value, Rose.Capabilities.Null_Capability));

   ---------------
   -- Increment --
   ---------------

   procedure Increment (Item : Gauge_Client; By : Rose.Words.Word) is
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
     (Client        : out Gauge_Client;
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
         Set_Label_Endpoint,
         Reset_Endpoint);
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
      Client.Set_Label := Caps (Set_Label_Index + 1);
      Client.Reset := Caps (Reset_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client    : out Gauge_Client;
      Badge     : Rose.Capabilities.Capability;
      Increment : Rose.Capabilities.Capability;
      Value     : Rose.Capabilities.Capability;
      Set_Label : Rose.Capabilities.Capability;
      Reset     : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Badge := Badge;
      Client.Increment := Increment;
      Client.Value := Value;
      Client.Set_Label := Set_Label;
      Client.Reset := Reset;
      Client.Is_Open := True;
   end Open_Cap_Set;

   -----------
   -- Reset --
   -----------

   procedure Reset (Item : Gauge_Client) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Reset);
      if Item.Reset = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Reset;

   ---------------
   -- Set_Label --
   ---------------

   procedure Set_Label (Item : Gauge_Client; Label : Rose.Words.Word) is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Set_Label);
      Rose.System_Calls.Send_Word (Params, Label);
      if Item.Set_Label = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
   end Set_Label;

   -----------
   -- Value --
   -----------

   function Value (Item : Gauge_Client) return Rose.Words.Word is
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

end Rose.Interfaces.Gauge.Client;
