with Rose.System_Calls;

package body Rose.Interfaces.Timer.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Timer_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Set_Timer);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Timer_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   -----------------------
   -- Get_Set_Timer_Cap --
   -----------------------

   function Get_Set_Timer_Cap
     (Item : Timer_Client)
      return Rose.Capabilities.Capability
   is (Item.Set_Timer);

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   -----------------------------
   -- Has_Set_Timer_Operation --
   -----------------------------

   function Has_Set_Timer_Operation
     (Item : Timer_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Set_Timer,
      Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Timer_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (1 => Set_Timer_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
      Last_Error := Rose.Invocation.OK;
      Rose.System_Calls.Bind
        (Interface_Cap,
         Bind_Ids (1 .. 1),
         Caps (1 .. 1),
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
      Client.Set_Timer := Caps (Set_Timer_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client    : out Timer_Client;
      Set_Timer : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Set_Timer := Set_Timer;
      Client.Is_Open := True;
   end Open_Cap_Set;

   ---------------
   -- Set_Timer --
   ---------------

   function Set_Timer
     (Item         : Timer_Client;
      Milliseconds : Rose.Words.Word;
      Cap          : Rose.Capabilities.Capability)
      return Rose.Interfaces.Cap.Client.Cap_Client
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Set_Timer);
      Rose.System_Calls.Send_Word (Params, Milliseconds);
      Rose.System_Calls.Send_Cap (Params, Cap);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Set_Timer = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      declare
         Result : Rose.Interfaces.Cap.Client.Cap_Client;
      begin
         Rose.Interfaces.Cap.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
         return Result;
      end;
   end Set_Timer;

end Rose.Interfaces.Timer.Client;
