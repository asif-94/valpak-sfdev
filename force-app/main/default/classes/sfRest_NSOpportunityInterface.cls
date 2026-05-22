@RestResource(urlMapping='/NSOpportunityInterface/*')
global with sharing class sfRest_NSOpportunityInterface {

    public sfRest_NSOpportunityInterface() {

    }

    @HttpGet
    global static myOpportunityData getOpportunityData(){

        Datetime current_datetime = datetime.now(); // Keep Cuurent Time

        // Get the Valpak Custom Settings and Read Org Defaults
        Valpak__c vpConfig;
        vpConfig = Valpak__c.getOrgDefaults();
        Datetime intf_st_Datetime = (DateTime) vpConfig.get(Valpak__c.NS_Oppt_Interface_Start_Date__c);
        system.debug(intf_st_Datetime);


        myOpportunityData myOpptResults = new myOpportunityData();

        myOpptResults.current_datetime = current_datetime;
        myOpptResults.Intf_Start_datetime = intf_st_Datetime;


        // Read all NS User Staff Data
        Map<Id, ZVP_UserStaff__c> mapUserStf = new map<ID, ZVP_UserStaff__c> ();
        for (ZVP_UserStaff__c u :[Select u.ZVP_User__c, u.Name From ZVP_UserStaff__c u
             where u.ZVP_Account__r.ZVP_External_ID__c = '0000003061'
             and u.ZVP_Active__c = true])
        mapUserStf.put(u.ZVP_User__c, u);

        // Find the List of Opportunity IDs that are Changed or Other Relations changed
        Set<Id> Ids = new Set<Id> { };
        Set<Id> OptIds = new Set<Id> { };
        for (Opportunity Oppt :[Select Id From Opportunity o
             Where o.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(Oppt.id);
        } // Oppt Hdr

        for (OpportunityLineItem Opptl :[Select ol.OpportunityId From OpportunityLineItem ol
             Where ol.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(Opptl.OpportunityId);
        } // Products/Lines

        for (OpportunityPartner Opptp :[Select op.OpportunityId From OpportunityPartner op
             Where op.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(Opptp.OpportunityId);
        } // Partner Relations


        for (OpportunityTeamMember Opptt :[Select OpportunityId From OpportunityTeamMember ot
             Where ot.LastModifiedDate >= :intf_st_Datetime Limit 1000]) {
            Ids.add(Opptt.OpportunityId);
        } // Oppt Team 


        // Find the Valid Opp IDs from Opportunity Object
        Map<Id, Opportunity> mapOpportunity = new map<ID, Opportunity> ();
        for (Opportunity Oppt :[Select Id, Name, ZVP_Opportunity_Number__c
             From Opportunity o
             Where o.id in :Ids
             and o.Account.Type = 'Sold-to Party'
             and(o.Probability >= 10 or
                 o.StageName = 'Closed Lost') Limit 1000 ]) {
            OptIds.add(Oppt.id);
            mapOpportunity.put(oppt.id, oppt);
        }

        // Now Read all the Opportunity Details for Ids and Other Details

        List<Opportunity> Oppts = [Select o.Id, o.Name, o.CreatedDate, o.CloseDate,
                                   o.ZVP_Opportunity_Number__c, o.ZVP_Opp_Sales_Org__c,
                                   o.ZVP_Opp_Sales_District__c,
                                   o.TotalOpportunityQuantity, o.StageName,
                                   o.Probability, o.Amount,
                                   o.AccountId, o.Account.ZVP_External_ID__c, o.Account.AccountNumber
                                   From Opportunity o
                                   Where o.id in :OptIds  Limit 1000 ];

        List<OpportunityLineItem> OpptLine = [Select o.Id, o.Description, o.OpportunityId,                                       o.ZVP_Opportunity_Item_Number__c, 
            o.ZVP_UoM__c,
            o.ZVP_Print_Price__c, o.ZVP_Print_Price_TB__c,
            o.ZVP_Insert_Price__c, o.ZVP_Insert_Price_TB__c,
            o.ZVP_Miscellaneous_Price__c, o.ZVP_Postage_Price__c,
            o.ZVP_Remnant_Flag__c ,
            o.ZVP_Solo_Price__c, o.ZVP_Overweight_Price__c,
            o.ZVP_Valpak_com_Price__c, o.ZVP_On_Pak_Price__c,
            o.ZVP_Selective_Targeting_Price__c,
            o.ZVP_PlusOne_Print_Price__c,
            o.ZVP_PlusOne_Postage_Price__c,
            o.ZVP_PlusOne_Variable_Graphics__c ,
            o.ZVP_PlusOne_Unique_Codes__c ,
            o.ZVP_PlusOne_Address_Suppression__c,
            o.ZVP_Social_Price__c,
            o.UnitPrice, o.TotalPrice, o.Subtotal, o.SortOrder, 
            o.Quantity,
            o.Opportunity.ZVP_Opportunity_Number__c,
            o.PricebookEntry.Product2Id, o.PricebookEntry.Name,
            o.PricebookEntry.ProductCode,
            o.PricebookEntryId,
            o.ZVP_Account_Referral_Fee__c,
            o.ZVP_Account_Broker_Fee__c,
            o.ZVP_Account_Misc_Fee__c,
            o.ZVP_Account_Broker_Fee_Amount_1000__c,
            o.ZVP_Account_Misc_Fee_Amount_1000__c ,
            o.ZVP_Account_Referral_ID__c,
            o.ZVP_Account_Broker_Fee_ID__c
          From OpportunityLineItem o
           where o.OpportunityId in :OptIds  Limit 1000  ];

        List<OpportunityLineItemSchedule> OpptSch = [Select os.Id, os.Description,
                                                     os.ScheduleDate, os.Revenue, os.Quantity, os.OpportunityLineItemId,
                                                     os.OpportunityLineItem.OpportunityId,
                                                     os.OpportunityLineItem.ZVP_Opportunity_Item_Number__c
                                                     From OpportunityLineItemSchedule os
                                                     where os.OpportunityLineItem.OpportunityId in :OptIds  Limit 1000 ];

        List<OpportunityTeamMember> OpptTeam = [Select ot.OpportunityId, ot.Id,
                                                ot.UserId, ot.TeamMemberRole,
                                                ot.Opportunity.ZVP_Opportunity_Number__c
                                                From OpportunityTeamMember ot
                                                Where ot.OpportunityId in :OptIds
                                                and ot.TeamMemberRole in('Account Executive', 'Account Manager')  Limit 1000 ];


        List<OpportunityPartner> OpptPartners = [Select op.Role, op.Id,
                                                 op.AccountTo.AccountNumber, op.AccountToId, 
                    op.AccountTo.ZVP_External_ID__c,
                   op.Opportunity.Name, op.OpportunityId,
                   op.Opportunity.ZVP_Opportunity_Number__c
     From OpportunityPartner op
     Where op.OpportunityId in :OptIds
       and op.role in('NS End Advertiser',
          'Territory FEE Franchise',
          'Referral Franchise')  Limit 1000 ];


        for (Opportunity o : Oppts) {
            myOpptResults.nsOppts.add(new NSOpptHdr(o));
        } // Oppt      

        for (OpportunityLineItem ol : OpptLine) {
            myOpptResults.nsOpptProd.add(new NSOpptProd(ol));
// Send Franchise Referral vendor ID to SAP as a Partner        
            if ( !Util.isBlank(ol.ZVP_Account_Referral_ID__c) ) {
             NSOpptPartners nsop1 = new NSOpptPartners();
             nsop1.id = ol.OpportunityId;
             nsop1.OpptNumber = Integer.Valueof(ol.Opportunity.ZVP_Opportunity_Number__c);
             nsop1.role = 'NS Referral Vendor';
             nsop1.Partner_External_ID = ol.ZVP_Account_Referral_ID__c;
             myOpptResults.NSOpptPartners.add(nsop1);
            }       // Oppt Acct Referral Vendor
// Send Franchise BrokerFee vendor ID to SAP as a Partner       
            if ( !Util.isBlank(ol.ZVP_Account_Broker_Fee_ID__c ) ) {
             NSOpptPartners nsop2 = new NSOpptPartners();
             nsop2.id = ol.OpportunityId;
             nsop2.OpptNumber = Integer.Valueof(ol.Opportunity.ZVP_Opportunity_Number__c);
             nsop2.role = 'NS BrokerFee Vendor';
             nsop2.Partner_External_ID = ol.ZVP_Account_Broker_Fee_ID__c;
             myOpptResults.NSOpptPartners.add(nsop2);
            }       // Oppt Acct Broker Fee Vendor              
        } // Oppt Lines

        for (OpportunityTeamMember ot : OpptTeam) {
            ZVP_UserStaff__c us = mapUserStf.get(ot.Userid);
            if (us != null)
            myOpptResults.nsOpptTeam.add(new NSOpptTeam(ot, us.Name));
        }

        for (OpportunityPartner op : OpptPartners) {
            myOpptResults.NSOpptPartners.add(new NSOpptPartners(op));
        } // Accts Partners

        for (OpportunityLineItemSchedule os : OpptSch) {
            Opportunity oh = mapOpportunity.get(os.OpportunityLineItem.OpportunityId);
            myOpptResults.nsOpptProdSchedule.add(new NSOpptProdSchedule(os, oh));
        } // Oppt Lines


        myOpptResults.NumResults = myOpptResults.nsOppts.size();

        // Update the Current Time to Settings to Keep Track Last Load
        vpConfig = Valpak__c.getOrgDefaults(); // Read Latest before Update
        vpConfig.NS_Oppt_Interface_Start_Date__c = current_datetime;
        upsert vpConfig;

        return myOpptResults;
    }

    global class myOpportunityData {
        public integer NumResults;
        public boolean Error;
        public string ErrorMessage;
        public Datetime current_datetime;
        public Datetime Intf_Start_datetime;
        public List<NSOpptHdr> nsOppts;
        public List<NSOpptTeam> nsOpptTeam;
        public List<NSOpptProd> nsOpptProd;
        public List<NSOpptProdSchedule> nsOpptProdSchedule;
        public List<NSOpptPartners> nsOpptPartners;

        public myOpportunityData() {
            NumResults = 0;
            Error = false;
            ErrorMessage = '';
            current_datetime = datetime.now();
            Intf_Start_datetime = null;
            nsOppts = new list<NSOpptHdr> ();
            nsOpptProd = new List<NSOpptProd> ();
            nsOpptProdSchedule = new List<NSOpptProdSchedule> ();
            nsOpptTeam = new List<NSOpptTeam> ();
            nsOpptPartners = new List<NSOpptPartners> ();

        }
    }

    global class NSOpptHdr {
        public Integer OpptNumber;
        public Id OpportunityId;
        public String Name; // Oppt name
        public string Account_External_ID; // Account External Id
        public string AccountNumber;
        public Date CloseDate;
        public Double Amount;
        public Double Probability;
        public String Stage;
        public String SalesOrg;
        public String Sales_District;


        //  private NSOpptHdr() {   }      
        public NSOpptHdr(Opportunity o) {
            this.OpportunityId = o.id;
            this.Name = o.name;
            this.Account_External_ID = o.Account.ZVP_External_ID__c;
            this.AccountNumber = o.Account.AccountNumber;
            this.CloseDate = o.CloseDate;
            this.Amount = o.Amount != null ? o.Amount.SetScale(2) : 0;
            this.Probability = o.Probability;
            this.Stage = o.StageName;
            this.OpptNumber = Integer.Valueof(o.ZVP_Opportunity_Number__c);
            this.Salesorg = o.ZVP_Opp_Sales_Org__c;
            this.Sales_District = o.ZVP_Opp_Sales_District__c;

        }
    } // NSOpptHdr

    global class NSOpptProd {
        public Id Id;
        public Id OpportunityId;
        public Integer OpptNumber;
        public Integer OpptItemNumber;
        public String Product;
        public string OpptLineDesc;
        public Double Quantity;
        public string Uom;
        public Double UnitPrice;
        public Double Z008_Price;
        public Double Z013_Price;
        public Double Z320_Price;        
        public Double Z500_Price;
        public Double Z056_Price;
        public Double Z305_Price;
        public Double Z006_Price;
        public Double Z007_Price;
        public Double Z039_Price;
        public Double Z018_Price;
        public Double Z025_Price;
        public Double Z114_Price;
        public Double Z325_Price;
        public Double Z116_Price;
        public Double Z119_Price;
        public Double Z315_Price;
        public Boolean Remnant_Flag;
        public Double Z130_Price;
        public Double Z131_Price;
        public Double Z132_Price;


        //  private NSOpptProd() {  }      
        public NSOpptProd(OpportunityLineItem ol) {
            this.id = ol.id;
            this.OpportunityId = ol.Opportunity.id;
            this.OpptNumber = Integer.Valueof(ol.Opportunity.ZVP_Opportunity_Number__c);
            this.OpptItemNumber = Integer.Valueof(ol.ZVP_Opportunity_Item_Number__c);
            if ( ol.PricebookEntry.ProductCode != '' )
                this.Product = ol.PricebookEntry.ProductCode;
            else
                this.Product = ol.PricebookEntry.Name;
            this.OpptLineDesc = ol.Description;
            this.Quantity = ol.Quantity != null ? ol.Quantity.SetScale(3) : 0;
            this.uom = ol.ZVP_UoM__c;
            this.UnitPrice = ol.UnitPrice != null ? ol.UnitPrice.SetScale(2) : 0;
            this.Z008_Price = ol.ZVP_Insert_Price__c;
            this.Z013_Price = ol.ZVP_Print_Price__c;
            this.Z500_Price = ol.ZVP_Miscellaneous_Price__c;
            this.Z056_Price = ol.ZVP_Overweight_Price__c;
            this.Z320_Price = ol.ZVP_Postage_Price__c;
            this.Z305_Price = ol.ZVP_Solo_Price__c;
            this.Z006_Price = ol.ZVP_Print_Price_TB__c;
            this.Z007_Price = ol.ZVP_Insert_Price_TB__c;
            this.Z039_Price = ol.ZVP_Valpak_com_Price__c;
            this.Z018_price = ol.ZVP_Account_Referral_Fee__c +
                                ol.ZVP_Account_Broker_Fee__c +
                                ol.ZVP_Account_Misc_Fee__c;
            this.Z025_price = ol.ZVP_Account_Broker_Fee_Amount_1000__c +
                                ol.ZVP_Account_Misc_Fee_Amount_1000__c;
            this.Z114_price = ol.ZVP_On_Pak_Price__c;
            this.Z325_price = ol.ZVP_Selective_Targeting_Price__c;
            this.Z116_Price = ol.ZVP_PlusOne_Print_Price__c;
            this.Z119_price = ol.ZVP_PlusOne_Postage_Price__c;
            this.Z315_price = ol.ZVP_Social_Price__c;
            this.Remnant_Flag  = ol.ZVP_Remnant_Flag__c ;
            this.Z130_price = ol.ZVP_PlusOne_Variable_Graphics__c;
            this.Z131_price = ol.ZVP_PlusOne_Unique_Codes__c;
            this.Z132_price = ol.ZVP_PlusOne_Address_Suppression__c;

        }
    } // NSOpptProd

    global class NSOpptProdSchedule {
        public Id Id;
        public Id OpportunityId;
        public Integer OpptNumber;
        public Integer OpptItemNumber;
        public Date Sch_Date;
        public Double Sch_Quantity;
        public Double Sch_Revenue;
        //  private NSOpptProdSchedule() {  }      
        public NSOpptProdSchedule(OpportunityLineItemSchedule ols, Opportunity oh) {
            this.id = ols.id;
            this.OpportunityId = ols.OpportunityLineItem.OpportunityId;
            this.Sch_Date = ols.ScheduleDate;
            this.Sch_Quantity = ols.Quantity != null ? ols.Quantity.SetScale(3) : 0;
            this.Sch_Revenue = ols.Revenue != null ? ols.Revenue.SetScale(2) : 0;
            this.OpptNumber = Integer.Valueof(oh.ZVP_Opportunity_Number__c);
            this.OpptItemNumber = Integer.Valueof(ols.OpportunityLineItem.ZVP_Opportunity_Item_Number__c);
        }
    } // NSOpptProdSchedule

    global class NSOpptTeam {
        public Id Id;
        public Id OpportunityId;
        public Integer OpptNumber;
        public String TeamMemberRole;
        public string StaffId;

        //  private NSOpptTeam() {  }      
        public NSOpptTeam(OpportunityTeamMember ot, String Staff) {
            this.id = ot.id;
            this.OpportunityId = ot.OpportunityId;
            this.TeamMemberRole = ot.TeamMemberRole;
            this.StaffId = Staff;
            this.OpptNumber = Integer.Valueof(ot.Opportunity.ZVP_Opportunity_Number__c);
        }
    } // NSOpptTeam

    global class NSOpptPartners {
        public Id Id;
        public Id OpportunityId;
        public String Role;
        public Integer OpptNumber;
        public string Partner_External_ID;
        public NSOpptPartners() {   }      
        public NSOpptPartners(OpportunityPartner op) {
            this.id = op.id;
            this.OpportunityId = op.OpportunityId;
            this.Role = op.Role;
            this.OpptNumber = Integer.Valueof(op.Opportunity.ZVP_Opportunity_Number__c);
            this.Partner_External_ID = op.AccountTo.ZVP_External_ID__c;
        }
    } // NSOpptPartners



}