with Rose.System_Calls;
with Rose.Words;

package body Rose.Interfaces.Meter.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Meter_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Sample);
      Rose.System_Calls.Delete_Cap (Client.Kind);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Meter_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   ------------------
   -- Get_Kind_Cap --
   ------------------

   function Get_Kind_Cap
     (Item : Meter_Client)
      return Rose.Capabilities.Capability
   is (Item.Kind);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   --------------------
   -- Get_Sample_Cap --
   --------------------

   function Get_Sample_Cap
     (Item : Meter_Client)
      return Rose.Capabilities.Capability
   is (Item.Sample);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ------------------------
   -- Has_Kind_Operation --
   ------------------------

   function Has_Kind_Operation
     (Item : Meter_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Kind, Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Sample_Operation --
   --------------------------

   function Has_Sample_Operation
     (Item : Meter_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Sample,
      Rose.Capabilities.Null_Capability));

   ----------
   -- Kind --
   ----------

   function Kind
     (Item : Meter_Client)
      return Rose.Interfaces.Core.Units.Unit_Kind
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Kind);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Kind = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      return Rose.Interfaces.Core.Units.Unit_Kind'Val
        (Rose.System_Calls.Get_Word (Params, 0));
   end Kind;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Meter_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Sample_Endpoint,
         Kind_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 2),
         Caps (1 .. 2),
         Bind_Error);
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
      Client.Sample := Caps (Sample_Index + 1);
      Client.Kind := Caps (Kind_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client : out Meter_Client;
      Sample : Rose.Capabilities.Capability;
      Kind   : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Sample := Sample;
      Client.Kind := Kind;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ------------
   -- Sample --
   ------------

   procedure Sample
     (Item  : Meter_Client;
      Every : Rose.Interfaces.Core.Units.Duration;
      Used  : out Rose.Interfaces.Core.Units.Bytes)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Sample);
      Rose.System_Calls.Send_Word (Params, Rose.Words.Word_64 (Every));
      Rose.System_Calls.Receive_Words (Params, Rose.Invocation.Word_64_Words);
      if Item.Sample = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Used :=
        Rose.Interfaces.Core.Units.Bytes
          (Rose.System_Calls.Get_Word_64 (Params, 0));
   end Sample;

end Rose.Interfaces.Meter.Client;
