with Rose.System_Calls;

package body Rose.Interfaces.Exchange.Client is

   use type Rose.Invocation.Invocation_Error;

   Last_Error : Rose.Invocation.Invocation_Error := Rose.Invocation.OK;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Exchange_Client) is
   begin
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Create_Endpoint);
      Rose.System_Calls.Delete_Cap (Client.Split);
      Rose.System_Calls.Delete_Cap (Client.Rename);
      Rose.System_Calls.Delete_Cap (Client.Partner);
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ---------------------
   -- Create_Endpoint --
   ---------------------

   procedure Create_Endpoint
     (Item    : Exchange_Client;
      Id      : Rose.Words.Word_64;
      Receive : out Rose.Capabilities.Capability;
      Send    : out Rose.Capabilities.Capability)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Create_Endpoint);
      Rose.System_Calls.Send_Word (Params, Id);
      Rose.System_Calls.Receive_Caps (Params, 2);
      if Item.Create_Endpoint = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Receive := Rose.Invocation.Sent_Cap (Params, 0);
      Send := Rose.Invocation.Sent_Cap (Params, 1);
   end Create_Endpoint;

   -----------------------------
   -- Get_Create_Endpoint_Cap --
   -----------------------------

   function Get_Create_Endpoint_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Create_Endpoint);

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Last_Error --
   --------------------

   function Get_Last_Error
      return Rose.Invocation.Invocation_Error
   is (Last_Error);

   ---------------------
   -- Get_Partner_Cap --
   ---------------------

   function Get_Partner_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Partner);

   --------------------
   -- Get_Rename_Cap --
   --------------------

   function Get_Rename_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Rename);

   -------------------
   -- Get_Split_Cap --
   -------------------

   function Get_Split_Cap
     (Item : Exchange_Client)
      return Rose.Capabilities.Capability
   is (Item.Split);

   -----------------------------------
   -- Has_Create_Endpoint_Operation --
   -----------------------------------

   function Has_Create_Endpoint_Operation
     (Item : Exchange_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Create_Endpoint,
      Rose.Capabilities.Null_Capability));

   ---------------
   -- Has_Error --
   ---------------

   function Has_Error return Boolean is (Last_Error /= Rose.Invocation.OK);

   ---------------------------
   -- Has_Partner_Operation --
   ---------------------------

   function Has_Partner_Operation
     (Item : Exchange_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Partner,
      Rose.Capabilities.Null_Capability));

   --------------------------
   -- Has_Rename_Operation --
   --------------------------

   function Has_Rename_Operation
     (Item : Exchange_Client)
      return Boolean
   is (Rose.Capabilities."/="
     (Item.Rename,
      Rose.Capabilities.Null_Capability));

   -------------------------
   -- Has_Split_Operation --
   -------------------------

   function Has_Split_Operation
     (Item : Exchange_Client)
      return Boolean
   is (Rose.Capabilities."/=" (Item.Split, Rose.Capabilities.Null_Capability));

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Exchange_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array
        (1 .. Subprogram_Count) :=
        (others => Rose.Capabilities.Null_Capability);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Create_Endpoint_Endpoint,
         Split_Endpoint,
         Rename_Endpoint,
         Partner_Endpoint);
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
      Client.Create_Endpoint := Caps (Create_Endpoint_Index + 1);
      Client.Split := Caps (Split_Index + 1);
      Client.Rename := Caps (Rename_Index + 1);
      Client.Partner := Caps (Partner_Index + 1);
      Client.Is_Open := Last_Error = Rose.Invocation.OK;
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

   procedure Partner
     (Item       : Exchange_Client;
      Other      : out Exchange_Client;
      Label      : out String;
      Label_Last : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Partner);
      Rose.System_Calls.Receive_Buffer (Params, Label'Length);
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Partner = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Open (Other, Rose.Invocation.Sent_Cap (Params, 0));
      Rose.System_Calls.Copy_Text
        (Params,
         Natural (Rose.System_Calls.Get_Word_32 (Params, 0)),
         Label,
         Label_Last);
   end Partner;

   ------------
   -- Rename --
   ------------

   procedure Rename
     (Item      : Exchange_Client;
      Cap       : in out Rose.Capabilities.Capability;
      Name      : in out String;
      Name_Last : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Rename);
      Rose.System_Calls.Send_Cap (Params, Cap);
      Rose.System_Calls.Send_Text (Params, Name);
      Params.Control.Flags (Rose.Invocation.Writable_Buffer) := True;
      Rose.System_Calls.Receive_Words (Params, 1);
      Rose.System_Calls.Receive_Caps (Params, 1);
      if Item.Rename = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Cap := Rose.Invocation.Sent_Cap (Params, 0);
      Rose.System_Calls.Copy_Text
        (Params,
         Natural (Rose.System_Calls.Get_Word_32 (Params, 0)),
         Name,
         Name_Last);
   end Rename;

   -----------
   -- Split --
   -----------

   function Split
     (Item  : Exchange_Client;
      Whole : Rose.Capabilities.Capability;
      Part  : out Rose.Capabilities.Capability)
      return Rose.Capabilities.Capability
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      Rose.System_Calls.Initialize_Send (Params, Item.Split);
      Rose.System_Calls.Send_Cap (Params, Whole);
      Rose.System_Calls.Receive_Caps (Params, 2);
      if Item.Split = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      Last_Error := Rose.Invocation.OK;
      if Params.Control.Flags (Rose.Invocation.Error) then
         Last_Error := Params.Control.Error;
      end if;
      Part := Rose.Invocation.Sent_Cap (Params, 0);
      return Rose.Invocation.Sent_Cap (Params, 1);
   end Split;

end Rose.Interfaces.Exchange.Client;
