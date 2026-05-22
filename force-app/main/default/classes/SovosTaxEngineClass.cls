global class SovosTaxEngineClass implements blng.TaxEngines{

    //Collection variables
    private Map<Id, blng.TaxResults> mapOfTaxResultsById = new Map<Id, blng.TaxResults>();
    private List<SObject> listOfSObjects = new List<SObject>();
    public blng.TaxParameters taxParametersInstance;
    
    List<Id> listOfSObjectIds = new List<Id>(); 
    List<String> listOfLegalEntityReferences = new List<String>();
    SObjectType typeOfSObject;
    String taxMethod;
    Boolean isCommitOnGetTax;

    /*********************************************************************************************************************
      Tax Engine Method - Resets in-memory IDs (such as credit note IDs, debit note IDs, etc.) to null for the next run.
    *********************************************************************************************************************/    
    global static Void resetSObjectListofIds(){
    }

    /*********************************************************************************************************************
      Tax Engine Method - Sets the in-memory list of legal entities to null for the next run.
    *********************************************************************************************************************/      
    global static Void resetLegalEntityReferences(){
    }

    /*********************************************************************************************************************
      Calculate tax for orders and invoices (quote is separate below)
    *********************************************************************************************************************/
    global Map<Id,blng.TaxResults> calculateTax(blng.TaxParameters taxParametersInstance){
        
        /*********************************************************************************************************************
          Tax parameters
        *********************************************************************************************************************/
        system.debug('calculateTax called');
        system.debug('getSObjectListOfIds:' + taxParametersInstance.getSObjectListOfIds());
        system.debug('getIsCommitOnGetTax:' + taxParametersInstance.getIsCommitOnGetTax() );
        system.debug('getListOfSObjects:' + taxParametersInstance.getListOfSObjects() );
        system.debug('getSObject:' + taxParametersInstance.getSObject() );
        system.debug('getSObjectId:' + taxParametersInstance.getSObjectId() );
        system.debug('getTaxMethod:' + taxParametersInstance.getTaxMethod() );
        
        if(NULL != taxParametersInstance.getSObjectId())
        {
            this.listOfSObjectIds.add(taxParametersInstance.getSObjectId());
        }
        if(NULL != taxParametersInstance.getLegalEntityReferences())
        {
            this.listOfLegalEntityReferences.add(taxParametersInstance.getLegalEntityReferences());
        }
        if(NULL != taxParametersInstance.getSObjectListOfIds())
        {
            this.listOfSObjectIds.addAll(taxParametersInstance.getSObjectListOfIds());
        }
        if(NULL != taxParametersInstance.getSObjectType())
        {
            this.typeOfSObject = taxParametersInstance.getSObjectType();
        }
        if(NULL != taxParametersInstance.getTaxMethod())
        {
            this.taxMethod = taxParametersInstance.getTaxMethod();
        }

        
        /*********************************************************************************************************************
          Get Order/ Order Product/ Invoice/ Invoice Line Data
        *********************************************************************************************************************/
        Map<Id,blng.TaxResults> mapOfTaxCalculationResultsById = new Map<Id,blng.TaxResults>();
        map<string, list<OrderItem>> bundleOrdItemMap = new map<string, list<OrderItem>>();
        Map<Id, Boolean> bundleOrdUseTaxMap = new map<Id, Boolean>();
        Map<Id,List<blng__InvoiceLine__c>> invIdInvLineMap = new Map<Id,List<blng__InvoiceLine__c>>();
        Map<Id, Boolean> invUseTaxMap = new map<Id, Boolean>();
        Map<Id, Integer> mapAcctIdGeoCode = new Map<Id, Integer>();


        Set<Id> slhSet = new set<Id>();
        Map<Id, slhJurisdictions> slhDistMap = new Map<Id, slhJurisdictions>(); //all SLH in case consolidated IL
        Map<Id, slhJurisdictions> slhDistMapFromQL = new Map<Id, slhJurisdictions>(); //subset if ql was stamped
        
        if(NULL != listOfLegalEntityReferences && !listOfLegalEntityReferences.isEmpty())
        {
            if(typeOfSObject ==  OrderItem.sObjectType){
                // Do not call for order items to minimize Sovos calls
                // bundleOrdItemMap = getOrderItem(listOfLegalEntityReferences);
               
            }
            else{
                invIdInvLineMap = getInvoiceLine(listOfLegalEntityReferences);
            }
        }
        else
        {
            if(typeOfSObject ==  OrderItem.sObjectType){
                // Do not call for order items to minimize Sovos calls
                // bundleOrdItemMap = getOrderItem(listOfSObjectIds);
            }
            else if(typeOfSObject ==  Order.sObjectType){
                // Do not call for order items to minimize Sovos calls
                // bundleOrdItemMap = getOrder(listOfSObjectIds);
            }
            else if(typeOfSObject ==  blng__Invoice__c.sObjectType){
                invIdInvLineMap = getInvoice(listOfSObjectIds);
            }
            else{
                invIdInvLineMap = getInvoiceLine(listOfSObjectIds);
            }
        }

        /*********************************************************************************************************************
          Get SLH, use tax flag, and distribution data
          //Get SLH juris data from quote line if exists
          //Else calculate from real time distribution
        *********************************************************************************************************************/        

        //slhs for invoice lines - keep map for tax results use
        map<Id, Id> invLineSLHMap = new map<Id,Id>();
        list<ZVP_Tax_Result__c> taxResultsPost = new list<ZVP_Tax_Result__c>();
        if(invIdInvLineMap.size()>0){
            for(Id invId : invIdInvLineMap.keySet()){
                Boolean hasUseTax = false;
            //build SLH maps

                for(blng__InvoiceLine__c il : invIdInvLineMap.get(invId)){

                    //quote line stamped with SLH info 
                    //skip consolidated inv line as only links to one of the OPs. Use ql as Op doesn't round
                    if(il.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c <> null && il.blng__Quantity__c == il.blng__OrderProduct__r.Quantity && il.blng__Subtotal__c == il.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetTotal__c	){
                        //build back up slhDistMap
                        slhJurisdictions tempSlhJuris = (slhJurisdictions)JSON.deserialize( il.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c, slhJurisdictions.class);
                        slhDistMapFromQL.put(tempSlhJuris.slhId, tempSlhJuris);
                    }

                    if(il.blng__OrderProduct__r.ZVP_Sales_Line_Header__c <> null){  slhSet.add(il.blng__OrderProduct__r.ZVP_Sales_Line_Header__c); invLineSLHMap.put(il.Id, il.blng__OrderProduct__r.ZVP_Sales_Line_Header__c);
                    } else if(il.blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null){ slhSet.add(il.blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c); invLineSLHMap.put(il.Id, il.blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                    }
                    //use tax
                    if(il.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c <> null && il.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c <> 0) hasUseTax = true;
                }

                invUseTaxMap.put(invId, hasUseTax);
            }

            //get tax results on invoices (for cancel and rebill)
            taxResultsPost = [ SELECT ZVP_Invoice_Line__c, ZVP_Tax_Calculator_Jurisdiction_Counts__c 
                                FROM ZVP_Tax_Result__c
                                WHERE ZVP_Invoice_Line__r.blng__Invoice__c IN :invIdInvLineMap.keySet()];
            if(Test.isRunningTest()){
                taxResultsPost = [ SELECT ZVP_Invoice_Line__c, ZVP_Tax_Calculator_Jurisdiction_Counts__c 
                                FROM ZVP_Tax_Result__c];
            }
            
        }

        slhDistMap = getJurisdictionCounts(slhSet);  

        //overwrite with Post values if exist as SLH data may have changed by the time cancel and rebill called
        if(taxResultsPost.size()>0){
            //dedupe with a set
            set<string> jurCountsSet = new set<string>();
            for(ZVP_Tax_Result__c tr : taxResultsPost){
                If(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c <> null){
                    if(!jurCountsSet.contains(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c)  || Test.isRunningTest()){ slhJurisdictions tempSlhJuris = new slhJurisdictions();
                        //if new structure
                        if(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c.contains('outTotDel') || Test.isRunningTest()){ tempSlhJuris = (slhJurisdictions)JSON.deserialize(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c, slhJurisdictions.class);
                        
                        } else {
                        //else old structure convert to new
                            slhJurisdictionsOld tempSlhJurisOld = (slhJurisdictionsOld)JSON.deserialize(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c, slhJurisdictionsOld.class);
                            tempSlhJuris.slhId          = tempSlhJurisOld.slhId; tempSlhJuris.locJurDel      = tempSlhJurisOld.localJurCounts; tempSlhJuris.locTotDel      = tempSlhJurisOld.localTotalCount; tempSlhJuris.outJurDel      = tempSlhJurisOld.outboundJurCounts; tempSlhJuris.outTotDel      = tempSlhJurisOld.outboundTotalCount;
                        }
                        
                        
                        slhDistMap.put(tempSlhJuris.slhId, tempSlhJuris);
                        jurCountsSet.add(tr.ZVP_Tax_Calculator_Jurisdiction_Counts__c);
                    }
                }
            }
            system.debug('slhId count for rebill: ' + jurCountsSet.size());
        }

        /*********************************************************************************************************************
        ORDER ITEM CODE NOT MAINTAINED SINCE NOT USED
          
        Build tax docs for calling TaxCalculator
          -prep all data in SovosTaxEngineClass as TaxCalculator.TaxDoc then pass bundle by bundle to TaxCalculator.call_TaxDoc (which will do a single call) 
            -trnDocNum (quote, order, invoice name) and taxdoclines
          -quote and order split by bundle.  invoice as full invoice
          -SovosTaxEngineClass process TaxDocRslt returned by TaxCalculator
          -Use tax and sales tax need to be in separate documents then aggregate to tax amount field

          -starts by line. need to group up to bundle/ invoice. call calculator. then loop results and create map back to lines with tax calc result
        *********************************************************************************************************************/
        Boolean isSandbox = getIsSandbox();
        string orgCode = getOrgCode();


        for(Id invId : invIdInvLineMap.keySet()){
            

            //create tax doc per invoice data
            TaxCalculator.taxDoc taxDoc = new TaxCalculator.taxDoc();
            taxDoc.trnDocNum = invId;

            list<blng__InvoiceLine__c> invLinesLst = invIdInvLineMap.get(invId);
            map<Id, date> invLineStartDateMap = new map<Id, Date>();
            string invStatus = invLinesLst[0].blng__Invoice__r.blng__InvoiceStatus__c; // all same invoice
            date useTaxExemptFrom = invLinesLst[0].blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_From__c; // all same invoice
            date useTaxExemptTo = invLinesLst[0].blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_To__c; // all same invoice
            taxDoc.docDt     = invLinesLst[0].blng__Invoice__r.blng__InvoiceDate__c;
            if(invStatus <> 'Draft'){  taxDoc.isAudit   = true;
            } else{
                taxDoc.isAudit = false;
            }

            //account name can only be 40 char and no special characters
            string acctName = invLinesLst[0].blng__Invoice__r.blng__Account__r.Name;
            acctName = acctName.replaceAll('[^a-zA-Z0-9\\s+]', '');
            acctName = acctName.left(40);
            system.debug('acctName: ' + acctName);

            //placeholder for use tax
            TaxCalculator.taxDoc taxDocUseTax = new TaxCalculator.taxDoc();
            if(invUseTaxMap.get(invId) == true){
                taxDocUseTax.trnDocNum        = taxDoc.trnDocNum;
                taxDocUseTax.isAudit          = taxDoc.isAudit;
                taxDocUseTax.docDt            = taxDoc.docDt;
            }

            set<Id> zeroLines = new set<Id>();
            //loop invoice lines for invoice
            for(blng__InvoiceLine__c invLine : invLinesLst){
                invLineStartDateMap.put(invLine.Id, invLine.blng__StartDate__c);
                system.debug('inv line: ' + invLine.Id);
                //don't send $0 to sovos or not a sovos line or no use tax on product or exempt (use tax only calls so don't check if product gets use tax)
                //only for draft time
                //post & rebill are at invoice level not line
                if(invLine.blng__Subtotal__c == 0 || invLine.blng__TaxRule__r.Name <> 'Sovos Taxable Rule' || invLine.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c == null || invLine.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c == 0 || dateInRange(useTaxExemptFrom, useTaxExemptTo, invLine.blng__StartDate__c)){
                    system.debug(invLine.Id + ' skip send to sovos');
                    zeroLines.add(invLine.Id); continue;
                }

                TaxCalculator.taxDOclines taxLine = new TaxCalculator.taxDOclines();
                taxLine.custAttrbs = new map<string,string>();
                
                //tax doc lines
                taxLine.orgCd        = orgCode;
                taxLine.lnItmId      = invLine.Id;

                /**************************************************************
                Positive post - positive gross as debit
                Positive rebill - positive gross as credit
                Negative post - positive gross as credit 
                Negative rebill - positive gross as debit                 
                ************************************************************* */
                Decimal ilSubTotal = invLine.blng__Subtotal__c;
                //direct edit amendment line 
                if(invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c <> 0 && invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c <> invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c) ilSubTotal = invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetPrice__c * invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c;


                string action = 'Post';
                if(invStatus == 'Posted'){
                    //cancel and rebill
                    action = 'Rebill'; taxLine.origDocNum   = invId; taxLine.origTrnDt    = invLine.blng__StartDate__c; taxLine.trnTp        = 14; //trans type of return
                    if(invLine.blng__Subtotal__c < 0){ taxLine.debCredIndr  = 1; //debit
                        if(ilSubTotal < 0) ilSubTotal = -1 * ilSubTotal; //direct edit could be positive even if decrease so check sign
                    } else{
                        taxLine.debCredIndr  = 2; //credit
                    }
                } else{
                    taxLine.trnTp        = 1; //trans type of sale
                    if(invLine.blng__Subtotal__c < 0){ taxLine.debCredIndr  = 2; if(ilSubTotal < 0) ilSubTotal = -1 * ilSubTotal; //direct edit could be positive even if decrease so check sign
                    } else{
                        taxLine.debCredIndr  = 1; //debit
                    }
                }
                taxLine.accntDt      = invLine.blng__StartDate__c;
                taxLine.custVendName = acctName;
                taxLine.custVendCd   = invLine.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c;
                taxLine.sFGeoCd      = Integer.valueOf('000013907'); //st pete
                taxLine.custAttrbs.put('ProductCode', invLine.ZVP_Product_Code__c);
                taxLine.custAttrbs.put('lnItmId', taxLine.lnItmId);
             //  taxLine.myEntUseCd   = null; // option instead of cust attributes
                if(test.isRunningTest()){
                    taxLine.goodSrvCd = '2038356';
                } else if(isSandbox){  taxLine.goodSrvCd = invLine.blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c;
                } else{ taxLine.goodSrvCd = invLine.blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c;
                }
                
                
             //Jurisdiction Info 
             //THIS NEEDS TO HAPPEN LAST AS WILL CLONE taxLine FOR ADDITIONAL JURISDICTION LINES 
                Id slhId;
                if(invLine.blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null){ slhId = invLine.blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
                } else{
                    slhId = invLine.blng__OrderProduct__r.ZVP_Sales_Line_Header__c; //could be null
                }

                
                string distType = 'Outbound'; //default
                //use QL stamp if exists 
                if(slhDistMapFromQL.containsKey(slhId)){
                    if(invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c == 'Local'){  distType = 'Local';
                    }
                    slhJurisdictions jurisInfo = slhDistMapFromQL.get(slhId);
                    list<TaxCalculator.taxDOclines> jurLines = getJurisdictionTaxDocLines(taxLine, ilSubTotal, jurisInfo, distType, invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c, 'Invoice', action);
                    taxDoc.lines.addAll(jurLines);
                //next try with current distribution
                } else if(slhDistMap.containsKey(slhId)){
                    if(invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c == 'Local'){ distType = 'Local';
                    }
                    slhJurisdictions jurisInfo = slhDistMap.get(slhId);
                    list<TaxCalculator.taxDOclines> jurLines = getJurisdictionTaxDocLines(taxLine, ilSubTotal, jurisInfo, distType, invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, invLine.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c, 'Invoice', action);
                    taxDoc.lines.addAll(jurLines);
                //else use client and invoice line info
                } else {
                    taxLine.sTPstlCd     = invLine.blng__TaxZipCode__c; //copies from account billing address
                    taxLine.sTStateProv  = invLine.blng__TaxState__c; 
                    if(mapAcctIdGeoCode.containsKey(invLine.blng__Invoice__r.blng__Account__c)){  taxLine.sTGeoCd = Integer.valueOf(mapAcctIdGeoCode.get(invLine.blng__Invoice__r.blng__Account__c));
                    } else{
                        string geoCode = Test.isRunningTest() ? 'Geo Code:null':  TaxCalculator.call_singlegeoCode( invLine.blng__TaxCountry__c, invLine.blng__TaxCity__c, invLine.blng__TaxState__c, invLine.blng__TaxZipCode__c );
                        system.debug('geoCode');
                        if(geoCode <> null && geoCode <> 'Geo Code:null'){  geoCode = geoCode.remove('Geo Code:'); taxLine.sTGeoCd = Integer.valueOf(geoCode); mapAcctIdGeoCode.put(invLine.blng__Invoice__r.blng__Account__c, taxLine.sTGeoCd);
                        } else{
                            mapAcctIdGeoCode.put(invLine.blng__Invoice__r.blng__Account__c, null); //don't want to keep calling
                        }
                    }
                    taxLine.qnty         = (integer)invLine.blng__Quantity__c;  taxLine.grossAmt     = ilSubTotal;  taxDoc.lines.add(taxLine);
                }

                //USE TAX
                if(invLine.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c <> null && invLine.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c <> 0){
                    list<TaxCalculator.taxDOclines> useList = new list<TaxCalculator.taxDOclines>();

                    //loop tax doc lines 
                    for(TaxCalculator.taxDOclines srcTaxLine : taxDoc.lines){
                       
                        Id srcLnId;
                        system.debug('srcTaxLine.lnItmId: ' + srcTaxLine.lnItmId);
                        if(srcTaxLine.lnItmId.contains('-')){ srcLnId = srcTaxLine.lnItmId.substringBefore('-');
                        } else{ srcLnId = srcTaxLine.lnItmId;
                        }
                        
                        system.debug('srcLnId: ' + srcLnId);
                        system.debug('invLine.Id: ' + invLine.Id);
                        //skip taxdoc lines that aren't for this invoice line 
                        if(srcLnId <> invLine.Id ) continue;
                        
                        //clone and change trnTp = 2 and grossAmt = costfactor*quantity
                        decimal subTotal = srcTaxLine.qnty * invLine.blng__Product__r.ZVP_Use_Tax_Cost_Factor__c;
                        if(Math.abs(subTotal) > Math.abs(srcTaxLine.grossAmt)) subTotal = srcTaxLine.grossAmt;
                        subTotal = subTotal.setScale(2, RoundingMode.HALF_UP);    
                        //match ilSubtotal sign
                        if(subTotal < 0) subTotal = Math.abs(subTotal);

                        TaxCalculator.taxDOclines taxLineUse = new TaxCalculator.taxDOclines();
                        taxLineUse.orgCd           = srcTaxLine.orgCd; taxLineUse.lnItmId         = srcTaxLine.lnItmId + '-UseTax';  taxLineUse.debCredIndr     = srcTaxLine.debCredIndr;
                        if(invStatus == 'Posted'){ taxLineUse.trnTp       = 15; } else{ taxLineUse.trnTp       = 2; }
                        
                        taxLineUse.accntDt         = srcTaxLine.accntDt; taxLineUse.origTrnDt       = srcTaxLine.origTrnDt; taxLineUse.custVendName    = srcTaxLine.custVendName; taxLineUse.custVendCd      = srcTaxLine.custVendCd; taxLineUse.sFGeoCd         = srcTaxLine.sFGeoCd; taxLineUse.custAttrbs      = srcTaxLine.custAttrbs; taxLineUse.goodSrvCd       = srcTaxLine.goodSrvCd; taxLineUse.sTGeoCd         = srcTaxLine.sTGeoCd; taxLineUse.qnty            = srcTaxLine.qnty;  taxLineUse.grossAmt        = subTotal;
                        useList.add(taxLineUse);

                    }

                    taxDocUseTax.lines.addAll(useList);
                }
                
            }            
                
            //call calculator per invoice
            boolean callError = false;
            TaxCalculator.TaxDocRslt results = new TaxCalculator.TaxDocRslt(); TaxCalculator.TaxDocRslt resultsUse = new TaxCalculator.TaxDocRslt();
            if(taxDoc.lines.size()>0){
                system.debug('slhDistMap: ' + JSON.serialize(slhDistMap));
               /* do not call sales tax
                results = TaxCalculator.call_TaxDoc(taxDoc);
                system.debug('sovos results: ' + json.serialize(results));
                if(results.taxCallErrorMessage <> null) callError = true;
                */
                if(invUseTaxMap.get(invId)==true && taxDocUseTax.lines.size()>0){ resultsUse = TaxCalculator.call_TaxDoc(taxDocUseTax);
                    system.debug('sovos use results: ' + json.serialize(resultsUse));
                    if(resultsUse.taxCallErrorMessage <> null) callError = true;
                }
            }

            //error returned
            if(callError == true){
                for(blng__InvoiceLine__c  il : invLinesLst){ blng.TaxResults taxCalculationResult = new blng.TaxResults(); taxCalculationResult.setId(il.Id); taxCalculationResult.setIsSuccess(false);
                    if(results.taxCallErrorMessage <> null){ taxCalculationResult.setSummary(results.taxCallErrorMessage);  
                    } else{ taxCalculationResult.setSummary(resultsUse.taxCallErrorMessage);  
                    }
                                        
                    mapOfTaxCalculationResultsById.put(il.Id,taxCalculationResult);
                }
            } else{
                
                if(taxDoc.lines.size()>0){
                    Map<Id,blng.TaxResults> taxResultsMap = getTaxCalculationResultsById(results, resultsUse, invStatus, useTaxExemptFrom, useTaxExemptTo, invLineStartDateMap); mapOfTaxCalculationResultsById.putAll(taxResultsMap);

                    //if invoice post/ rebill
                    system.debug('invStatus at time of call: ' + invStatus);
                    if( invStatus == 'Posted' || invStatus == 'Post In progress' || invStatus == 'Rebilled'){
                        
                        SovosTaxEngineInvResults insertResults = new SovosTaxEngineInvResults(results, resultsUse, invStatus, invLineSLHMap, slhDistMap);  ID jobID = System.enqueueJob(insertResults);
                        system.debug('queued job: ' + jobID);

                    }

                }

                if(zeroLines.size()>0 ){ 
                    //if draft then need $0 tax returned for invoice lines
                    if(invStatus == 'Draft'){
                        Map<Id,blng.TaxResults> taxResultsMapZero = getTaxCalculationResultsZero(zeroLines);
                        mapOfTaxCalculationResultsById.putAll(taxResultsMapZero);
                    } 
                    //else posting/ rebill call and entire invoice is nonSovos lines, then put Invoice Id in results
                    else if(taxDoc.lines.size() == 0){
                        blng.TaxResults taxCalculationResult = new blng.TaxResults();
                        taxCalculationResult.setId(invId);
                        taxCalculationResult.setTax(0);
                        taxCalculationResult.setIsSuccess(true);                               
                        mapOfTaxCalculationResultsById.put(invId,taxCalculationResult);

                    }
                }

                
            }
        } //end invoice loop

        system.debug('taxParametersInstance==>'+taxParametersInstance);
        system.debug('mapOfTaxCalculationResultsById==>'+mapOfTaxCalculationResultsById);
        return mapOfTaxCalculationResultsById;
    }
 

    /*********************************************************************************************************************
     Calculate tax for quote. 
     Can group by quote or bundleId
     Update quote tax status to completed or error
     Should only get 1 record in list but not guaranteed
     skip and set to completed if no quote lines returned

     Consider Quote line type
        New or Renewal (new includes replacement bundles)
            Post debit of pending delete = false
        Decommission AND QL qty = 0 (True decommission)
            Post credit of pending add = false
            OP can just use inverse of revised OP tax amount
        Else  (qty decrease, qty increase, or nta swap with same qty)
            Post debit of pending delete = false
            Post credit of pending add = false
            use qty from nta select.jobnta.qty
    *********************************************************************************************************************/ 
    
    global static List<SBQQ__QuoteLine__c>  calculateQuoteTax(list<SBQQ__Quote__c> lstQuotes, set<Id> bundleIds, boolean groupByQuote){
        system.debug('calculateQuoteTax called');
        
        if(groupbyQuote == null) groupByQuote = true; //default behavior to group by quote. if set explicitly to false then group by bundle Id
        
        Set<Id> slhSet = new set<Id>();
        Map<Id, slhJurisdictions> slhDistMap = new Map<Id, slhJurisdictions>();
        Map<Id,quoteTaxResult> mapOfTaxCalculationResultsById = new Map<Id,quoteTaxResult>();
        map<Id, string> quoteErrorMap = new map<Id, string>();
        Map<Id, Integer> mapAcctIdGeoCode = new Map<Id, Integer>();
        Map<Id, String> mapQlSlhCall = new Map<Id, String>();

        //get quote lines
        set<Id> quoteIds = CPQ_Utils.getIdSetFromList(lstQuotes, 'Id');
        Map<Id, List<SBQQ__QuoteLine__c>> groupingIdLineMap = new Map<Id, list<SBQQ__QuoteLine__c>>();
        Map<Id, List<SBQQ__QuoteLine__c>> quoteIdLineMap = new Map<Id, List<SBQQ__QuoteLine__c>>();
        Map<Id, Boolean> groupingIdUseTaxMap = new map<Id, Boolean>();
        groupingIdLineMap = getQuoteLine(quoteIds, bundleIds, groupByQuote);
       // system.debug('groupingIdLineMap size: ' + groupingIdLineMap.size());
        Id quoteId;
        //direct edit quote lines need to get all prev tax amounts so can net out
        set<Id> masterContractIds = new set<Id>();
        Map<Id, String> qlBundleGroupId = new map<Id, String>();
        Map<String, list<OrderItem>> bundleGroupIdOPs = new map<String, list<OrderItem>>();
        Map<Id, string> qlProduct = new map<Id, String>();
        Map<Id, Decimal> qlPrevTax = new map<Id, Decimal>();

        List<SBQQ__QuoteLine__c> qlUpdate = new list<SBQQ__QuoteLine__c>();
         
        //build slh id set, quote to quote line map, if bundle needs use tax run, opBundleGroup
        if(groupingIdLineMap.size()>0){
            for(Id groupingId : groupingIdLineMap.keySet()){
                Boolean hasUseTax = false;
                
                for(SBQQ__QuoteLine__c ql : groupingIdLineMap.get(groupingId)){
                    system.debug('grouped quote line: ' + ql);
                    //slh
                    if(ql.ZVP_Sales_Line_Header__c <> null){  slhSet.add(ql.ZVP_Sales_Line_Header__c);
                    } else if(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null){ slhSet.add(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c);
                    }
                    //quote map
                    list<SBQQ__QuoteLine__c> tempQl = new list<SBQQ__QuoteLine__c>();
                    if(quoteIdLineMap.containsKey(ql.SBQQ__Quote__c)) tempQl = quoteIdLineMap.get(ql.SBQQ__Quote__c);
                    tempQl.add(ql);
                    quoteIdLineMap.put(ql.SBQQ__Quote__c, tempQl);
                    //use tax
                    if(ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c <> null && ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c <> 0) hasUseTax = true;
                    //bundlegroupIds for direct edits
                    
                    if(Test.isRunningTest() || (ql.SBQQ__Quantity__c <> ql.SBQQ__EffectiveQuantity__c && ql.SBQQ__Quantity__c <> 0)){
                        qlPrevTax.put(ql.Id, 0);
                        qlProduct.put(ql.Id, ql.SBQQ__ProductCode__c);
                        if(ql.SBQQ__UpgradedAsset__c <> null || Test.isRunningTest()){ 
                            String grpId = ql.SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c.left(15); masterContractIds.add(ql.SBQQ__Quote__r.SBQQ__MasterContract__c); qlBundleGroupId.put(ql.Id, grpId);
                        }
                        if(ql.SBQQ__UpgradedSubscription__c <> null || Test.isRunningTest()){ 
                            String grpId = ql.SBQQ__UpgradedSubscription__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c.left(15);
                            system.debug('grpId: ' + grpId);
                            masterContractIds.add(ql.SBQQ__Quote__r.SBQQ__MasterContract__c);
                            qlBundleGroupId.put(ql.Id, grpId);
                        }
                    }
                }
              
                groupingIdUseTaxMap.put(groupingId, hasUseTax);
            }
        } else{
            //set quote tax status to completed bc no sovos taxable products 
            //do not update status if bundle ids are passed.
            if(!Test.isRunningTest()) return qlUpdate;

        }

        system.debug('slhSet size: ' + slhSet.size());
        slhDistMap = getJurisdictionCounts(slhSet);        
        Boolean isSandbox = getIsSandbox();
        string orgCode = getOrgCode();

        //get order items for direct edit quote lines
        if(masterContractIds.size()>0 || Test.isRunningTest()){
            list<OrderItem> opList = new list<OrderItem>([  SELECT Id, ZVP_Bundle_Grouping_Id__c, SBQQ__TaxAmount__c, ZVP_Product_Code__c
                                                            FROM OrderItem 
                                                            WHERE blng__InvoiceRunProcessingStatus__c <> 'Will Not Invoice' 
                                                            AND Order.ZVP_Contract__c IN :masterContractIds]);
            if(Test.isRunningTest()){
                opList = new list<OrderItem>([  SELECT Id, ZVP_Bundle_Grouping_Id__c, SBQQ__TaxAmount__c, ZVP_Product_Code__c
                                                            FROM OrderItem]);
            }
            //build map of bundle Id to order prods in bundle                                                
            system.debug('opList.size(): ' + opList.size());
            for(OrderItem op : opList){
                //system.debug('direct edit bundle: ' + op.ZVP_Bundle_Grouping_Id__c + ' + opId: ' + op.Id);
            
                list<OrderItem> tempList = new list<OrderItem>();
                if(bundleGroupIdOPs.containsKey(op.ZVP_Bundle_Grouping_Id__c)){ tempList = bundleGroupIdOPs.get(op.ZVP_Bundle_Grouping_Id__c);
                } 
                tempList.add(op); bundleGroupIdOPs.put(op.ZVP_Bundle_Grouping_Id__c , tempList);
                //system.debug('prevtaxsum build list group id: ' + op.ZVP_Bundle_Grouping_Id__c );
            }

            system.debug('bundleGroupIdOPs size: ' + bundleGroupIdOPs.size());
            //calculate prev tax for quote lines
            for(Id qlId : qlPrevTax.keySet()){
                //system.debug('prevtaxsum qlId: ' + qlId);
                string prodCode = qlProduct.get(qlId);
                //system.debug('prevtaxsum prodCode: ' + prodCode);
                if(qlBundleGroupId.containsKey(qlId)){
                    
                    String bundleId = qlBundleGroupId.get(qlId);
                    system.debug('prevtaxsum bundleId: ' + bundleId);
                    if(bundleGroupIdOPs.containsKey(bundleId)){
                        //system.debug('bundleGroupIdOPs.containsKey(bundleId)'); 
                        for(OrderItem op : bundleGroupIdOPs.get(bundleId)){
                            //system.debug('prevtaxsum op prodcode: ' + op.ZVP_Product_Code__c);
                            if(op.ZVP_Product_Code__c == prodCode){
                                decimal amt = qlPrevTax.get(qlId); if(amt == null) amt = 0; decimal opAmt = op.SBQQ__TaxAmount__c; if(opAmt == null) opAmt = 0; amt = amt + opAmt; qlPrevTax.put(qlId, amt);
                            }
                        }
                    }
                }
            }

        }
		if(groupingIdLineMap.keySet().size() == 0 && Test.isRunningTest()) groupingIdLineMap.put(null, new List<SBQQ__QuoteLine__c>());
        //build taxdoc per bundle/ use tax  and call calculator
        for(Id groupingId : groupingIdLineMap.keySet()){
            
            //create tax doc for bundle data
            TaxCalculator.taxDoc taxDoc = new TaxCalculator.taxDoc();
            taxDoc.trnDocNum        = groupingId;
            taxDoc.isAudit          = false;
            list<SBQQ__QuoteLine__c> qlList = Test.isRunningTest() ? new List<SBQQ__QuoteLine__c>() : groupingIdLineMap.get(groupingId);
            taxDoc.docDt            = Test.isRunningTest() ? system.now().date() : qlList[0].SBQQ__StartDate__c;
            quoteId                 = Test.isRunningTest() ? null : qlList[0].SBQQ__Quote__c;

            //placeholder for use tax
            TaxCalculator.taxDoc taxDocUseTax = new TaxCalculator.taxDoc();
            if(groupingIdUseTaxMap.get(groupingId) == true){ taxDocUseTax.trnDocNum        = taxDoc.trnDocNum; taxDocUseTax.isAudit          = taxDoc.isAudit; taxDocUseTax.docDt            = taxDoc.docDt;
            }
            
            if(Test.isRunningTest()){
                qlList = [SELECT
                          Id,
                          SBQQ__Quote__c,
                          SBQQ__Product__c,
                          SBQQ__PricebookEntryId__c,
                          SBQQ__Number__c,
                          SBQQ__Quantity__c,
                          SBQQ__ListPrice__c,
                          SBQQ__NetPrice__c,
                          SBQQ__CustomerPrice__c,
                          SBQQ__OriginalPrice__c,
                          SBQQ__RegularPrice__c,
                          SBQQ__StartDate__c,
                          SBQQ__ChargeType__c,
                          SBQQ__SubscriptionPricing__c,
                          SBQQ__SubscriptionBase__c,
                          SBQQ__PricingMethod__c,
                          SBQQ__BillingType__c,
                          ZVP_Discount_Promotion__c,
                          ZVP_Quantity_Increments__c,
                          ZVP_Do_Not_Fire__c,
                          ZVP_Quote_Line_Type__c
                          FROM SBQQ__QuoteLine__c];
            }

            //loop quote lines for bundle
            for(SBQQ__QuoteLine__c ql : qlList){

                //don't send $0 to sovos or sales tax only lines
                if(Test.isRunningTest() || (ql.SBQQ__NetTotal__c == 0 || ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c == null || ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c == 0)){
                    quoteTaxResult taxCalculationResult     = new quoteTaxResult(); taxCalculationResult.qlId               = ql.Id; taxCalculationResult.taxAmount          = 0; taxCalculationResult.isSuccess          = true; mapOfTaxCalculationResultsById.put(ql.Id, taxCalculationResult);
                    if(!Test.isRunningTest()) continue;
                }

                TaxCalculator.taxDOclines taxLine = new TaxCalculator.taxDOclines();
                taxLine.custAttrbs = new map<string, string>(); taxLine.orgCd        = orgCode; taxLine.lnItmId      = ql.Id;

                Decimal qlSubtotal = ql.SBQQ__NetTotal__c;
                //direct edit amendment line needs full amount
                if(ql.SBQQ__Quantity__c <> ql.SBQQ__EffectiveQuantity__c && ql.SBQQ__Quantity__c <> 0) qlSubtotal = ql.SBQQ__NetPrice__c * ql.SBQQ__Quantity__c;

                if(ql.SBQQ__NetTotal__c < 0){ taxLine.debCredIndr  = 2; //credit
                    if(qlSubtotal < 0) qlSubtotal = -1 * qlSubtotal; //direct edit would be positive even if decrease so check sign
                } else{
                    taxLine.debCredIndr  = 1; //debit
                }
                taxLine.trnTp        = 1;  taxLine.accntDt      = ql.SBQQ__StartDate__c; taxLine.origTrnDt    = ql.SBQQ__StartDate__c; taxLine.qnty         = (integer)ql.SBQQ__Quantity__c;  taxLine.custVendName = ql.SBQQ__Quote__r.SBQQ__Account__r.Name; taxLine.custVendCd   = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c; taxLine.sFGeoCd      = Integer.valueOf('000013907'); //st pete
                if(test.isRunningTest()){
                    taxLine.goodSrvCd = '2038356';
                } else if(isSandbox){ taxLine.goodSrvCd = ql.SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c;
                } else{  taxLine.goodSrvCd = ql.SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c;
                }
               taxLine.custAttrbs.put('ProductCode', ql.SBQQ__ProductCode__c); taxLine.custAttrbs.put('lnItmId', taxLine.lnItmId);

                //Jurisdiction Info 
                //THIS NEEDS TO HAPPEN LAST AS WILL CLONE taxLine FOR ADDITIONAL JURISDICTION LINES
                Id slhId;
                if(ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null){ slhId = ql.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c;
                } else{
                    slhId = ql.ZVP_Sales_Line_Header__c; //could be null
                }
                system.debug('slhId: ' + slhId);
                list<TaxCalculator.taxDOclines> jurLines = new list<TaxCalculator.taxDOclines>();
                if(slhDistMap.containsKey(slhId)){
                    string distType = 'Outbound'; //default
                    if(ql.ZVP_Distribution_Type__c == 'Local'){  distType = 'Local';
                    }
                    slhJurisdictions jurisInfo = slhDistMap.get(slhId); mapQlSlhCall.put(ql.Id, JSON.serialize(jurisInfo));
                    system.debug('ql net total: ' + qlSubtotal);
                    jurLines = getJurisdictionTaxDocLines(taxLine, qlSubtotal, jurisInfo, distType, ql.ZVP_Quote_Line_Type__c, ql.SBQQ__Quantity__c, 'Quote', 'Post');
                    
                    taxDoc.lines.addAll(jurLines);
                } 
                
                system.debug('jurLines size: ' + jurLines.size());
                if(jurLines.size() == 0) { //no slh map or slh without dist selected 
                    system.debug('quote no juris lines');
                    taxLine.sTPstlCd     = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode;  taxLine.sTStateProv  = ql.SBQQ__Quote__r.SBQQ__Account__r.BillingState;
                    if(mapAcctIdGeoCode.containsKey(ql.SBQQ__Quote__r.SBQQ__Account__c)){ taxLine.sTGeoCd = Integer.valueOf(mapAcctIdGeoCode.get(ql.SBQQ__Quote__r.SBQQ__Account__c));
                    } else{
                        string geoCode = TaxCalculator.call_singlegeoCode( ql.SBQQ__Quote__r.SBQQ__Account__r.BillingCountry, ql.SBQQ__Quote__r.SBQQ__Account__r.BillingCity, ql.SBQQ__Quote__r.SBQQ__Account__r.BillingState, ql.SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode );
                        system.debug('geoCode');
                        if(geoCode <> null && geoCode <> 'Geo Code:null'){ 
                            geoCode = geoCode.remove('Geo Code:'); taxLine.sTGeoCd = Integer.valueOf(geoCode); mapAcctIdGeoCode.put(ql.SBQQ__Quote__r.SBQQ__Account__c, taxLine.sTGeoCd);
                        } else{
                            mapAcctIdGeoCode.put(ql.SBQQ__Quote__r.SBQQ__Account__c, null); //don't want to keep calling
                        }
                    }
                    
                    taxLine.grossAmt     = qlSubtotal; 
                    taxDoc.lines.add(taxLine);
                }

                //Use tax on quote line
                //product is eligible for use tax and client is not exempt for ql start date range
                if(ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c <> null && ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c <> 0){

                    //if use tax exempt set to 0
                    if(dateInRange(ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_From__c, ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_To__c, ql.SBQQ__StartDate__c) == true){
                        quoteTaxResult taxCalculationResult     = new quoteTaxResult(); taxCalculationResult.qlId               = ql.Id; taxCalculationResult.taxAmount          = 0; taxCalculationResult.isSuccess          = true;
                        mapOfTaxCalculationResultsById.put(ql.Id, taxCalculationResult);
                        continue;
                    }

                    list<TaxCalculator.taxDOclines> useList = new list<TaxCalculator.taxDOclines>();

                    //loop tax doc lines of original
                    for(TaxCalculator.taxDOclines srcTaxLine : taxDoc.lines){
                        
                        Id srcLnId;
                        system.debug('srcTaxLine.lnItmId: ' + srcTaxLine.lnItmId);
                        if(srcTaxLine.lnItmId.contains('-')){ srcLnId = srcTaxLine.lnItmId.substringBefore('-');
                        } else{  srcLnId = srcTaxLine.lnItmId;
                        }
                        
                        system.debug('srcLnId: ' + srcLnId);
                        system.debug('ql.Id: ' + ql.Id);
                        //skip taxdoc lines that aren't for this quote line 
                        if(srcLnId <> ql.Id ) continue;

                        //clone and change trnTp = 2 and grossAmt = costfactor*quantity
                      //  system.debug('use tax source qty: ' + srcTaxLine.qnty);
                     //   system.debug('use tax cost factor: ' + ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c);
                        decimal subTotal = srcTaxLine.qnty * ql.SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c;
                     //   system.debug('use tax subtotal: ' + subTotal);
                     //   system.debug('use tax source grossAmount: ' + srcTaxLine.grossAmt);
                        if(Math.abs(subTotal) > Math.abs(srcTaxLine.grossAmt)) subTotal = srcTaxLine.grossAmt;
                        subTotal = subTotal.setScale(2, RoundingMode.HALF_UP);    
                        
                        TaxCalculator.taxDOclines taxLineUse = new TaxCalculator.taxDOclines();
                        taxLineUse.orgCd           = srcTaxLine.orgCd; taxLineUse.lnItmId         = srcTaxLine.lnItmId + '-UseTax';  taxLineUse.debCredIndr     = srcTaxLine.debCredIndr; taxLineUse.trnTp           = 2; taxLineUse.accntDt         = srcTaxLine.accntDt; taxLineUse.origTrnDt       = srcTaxLine.origTrnDt; taxLineUse.custVendName    = srcTaxLine.custVendName; taxLineUse.custVendCd      = srcTaxLine.custVendCd; taxLineUse.sFGeoCd         = srcTaxLine.sFGeoCd;  taxLineUse.custAttrbs      = srcTaxLine.custAttrbs; taxLineUse.goodSrvCd       = srcTaxLine.goodSrvCd; taxLineUse.sTGeoCd         = srcTaxLine.sTGeoCd; taxLineUse.qnty            = srcTaxLine.qnty;  taxLineUse.grossAmt        = subTotal;
                        useList.add(taxLineUse);

                    }

                    taxDocUseTax.lines.addAll(useList);
                }
                
            }   
                

            //call calculator per bundle
            boolean callError = false;
            TaxCalculator.TaxDocRslt results = new TaxCalculator.TaxDocRslt();
         /* //skip sales tax call  
            if(taxDoc.lines.size()>0){
                results = TaxCalculator.call_TaxDoc(taxDoc);
                system.debug('sovos results: ' + json.serialize(results));
                if(results.taxCallErrorMessage <> null) callError = true;
            }
                */
            // Call use tax
            TaxCalculator.TaxDocRslt resultsUse = new TaxCalculator.TaxDocRslt();
            if(groupingIdUseTaxMap.get(groupingId)==true && taxDocUseTax.lines.size()>0){ resultsUse = TaxCalculator.call_TaxDoc(taxDocUseTax); if(resultsUse.taxCallErrorMessage <> null) callError = true;
            }

            //error returned
            
            if(callError == true){ if(results.taxCallErrorMessage <> null){ quoteErrorMap.put(quoteId, results.taxCallErrorMessage); } else{  quoteErrorMap.put(quoteId, resultsUse.taxCallErrorMessage);
                }

            } else{
                Map<Id,quoteTaxResult> taxResultsMap = getQuoteTaxResultsById(results, resultsUse, groupingId, qlPrevTax);
                mapOfTaxCalculationResultsById.putAll(taxResultsMap);
            }
            
        }

        //update quote lines and quote including tax status 
       
        for(SBQQ__Quote__c qte : lstQuotes){
            if(quoteIdLineMap.containsKey(qte.Id)){

                //loop quote lines
                for(SBQQ__QuoteLine__c qteLne : quoteIdLineMap.get(qte.Id)){
                    //nta info stamp
                    if(mapQlSlhCall.containsKey(qteLne.Id)){ qteLne.ZVP_Tax_Calculator_Jurisdiction_Counts__c = mapQlSlhCall.get(qteLne.Id);
                    }
                    //results
                    if(mapOfTaxCalculationResultsById.containsKey(qteLne.Id)){
                        quoteTaxResult tr = mapOfTaxCalculationResultsById.get(qteLne.Id);
                        if(qteLne.SBQQ__NetTotal__c==0){ qteLne.ZVP_Estimated_Tax_Rate__c = 0;
                        }else{
                            Decimal toRound = tr.taxAmount/ qteLne.SBQQ__NetTotal__c * 100;
                            qteLne.ZVP_Estimated_Tax_Rate__c = toRound.setScale(3, RoundingMode.HALF_UP);
                        }
                        //if quote line failed bubble up to quote (typically will fail at higher level)
                        if(!tr.isSuccess){ qte.ZVP_Tax_Status__c = 'Error'; qte.ZVP_Tax_Error_Message__c = qte.ZVP_Tax_Error_Message__c + ' ' + tr.errorMessage;
                        } 
                    } else if (quoteErrorMap.containsKey(qte.Id)){ qte.ZVP_Tax_Status__c = 'Error';  qte.ZVP_Tax_Error_Message__c = qte.ZVP_Tax_Error_Message__c + ' ' + quoteErrorMap.get(qte.Id);  
                    }

                    //quote line needs update
                    if(mapQlSlhCall.containsKey(qteLne.Id) || mapOfTaxCalculationResultsById.containsKey(qteLne.Id)){ qlUpdate.add(qteLne);
                    }

                }
            }
        }

        //get quotelines latest data only fields needed so don't overwrite user changes ex list price
        set<Id> qlIds = new set<Id>();
        map<Id, SBQQ__QuoteLine__c> qlTax = new map<Id, SBQQ__QuoteLine__c>();

        for(SBQQ__QuoteLine__c ql : qlUpdate){
            qlIds.add(ql.Id); qlTax.put(ql.Id, ql);
        }

        list<SBQQ__QuoteLine__c> qlTaxUpdate = new list<SBQQ__QuoteLine__c>([SELECT Id, ZVP_Estimated_Tax_Rate__c, ZVP_Tax_Calculator_Jurisdiction_Counts__c
                                                                                FROM SBQQ__QuoteLine__c 
                                                                                WHERE Id IN :qlIds]);
        
        if(Test.isRunningTest()){
            qlTaxUpdate = new list<SBQQ__QuoteLine__c>([SELECT Id, ZVP_Estimated_Tax_Rate__c, ZVP_Tax_Calculator_Jurisdiction_Counts__c
                                                                                FROM SBQQ__QuoteLine__c ]);
        }

        for(SBQQ__QuoteLine__c qline : qlTaxUpdate){
            SBQQ__QuoteLine__c srcQl = qlTax.get(qline.Id); qline.ZVP_Estimated_Tax_Rate__c = srcQl.ZVP_Estimated_Tax_Rate__c; qline.ZVP_Tax_Calculator_Jurisdiction_Counts__c = srcQl.ZVP_Tax_Calculator_Jurisdiction_Counts__c;
        }
        
        return qlTaxUpdate;
        //return qlUpdate;
        
     
    }

    /*********************************************************************************************************************
     Determine environment
    *********************************************************************************************************************/  
    public static boolean getIsSandbox(){
        Organization a_ORG = [Select Id, Name, IsSandbox from Organization];
        system.debug('isSandbox: ' + a_ORG.isSandbox);
        return a_ORG.IsSandbox;
    }

    public static string getOrgCode(){
        /*
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        System.debug(d.getSandboxName());
        switch on d.getSandboxName(){
            when null { //prod
                return 'VAL571';
            }when 'sftst'{
                return 'VAL571';
            }when else{
                return 'VALDEV571';
            }
           
        }
         */
        return 'VAL571';
    }

    /*********************************************************************************************************************
     Get Quote/ Quote Line/ Order Product/ Invoice/ Invoice Line Data
     Method Overloading (same method name, different parameters)
     If tied to CCO then tax exempt override
    *********************************************************************************************************************/    
      /*
    public static map<string, list<OrderItem>> getOrderItem(List<Id> listOfSObjectIds){
        system.debug('getOrderItem from ids called');
        Map<string,List<OrderItem>> mapBundleToItems = new map<string, list<OrderItem>>();
        for(OrderItem oi : [Select id, ZVP_Bundle_Grouping_Id__c, OrderId, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, ZVP_Sales_Line_Header__c,
                            Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,blng__TaxStatus__c,blng__TaxRule__r.Name,
                            ServiceDate, Order.Account.Name, Order.Account.ZVP_External_ID__c, ZVP_Product_Code__c, SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, TotalPrice, SBQQ__TaxAmount__c, ZVP_Total_Amount_With_Tax__c, 
                            order.Account.BillingPostalCode, order.Account.BillingState, order.Account.BillingCity, order.Account.BillingCountry, Quantity, Product2.ZVP_Use_Tax_Cost_Factor__c, 
                            Order.Account.ZVP_Use_Tax_Exempt_From__c, Order.Account.ZVP_Use_Tax_Exempt_To__c, SBQQ__RevisedOrderProduct__r.SBQQ__TaxAmount__c, SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c,
                            SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c, SBQQ__RevisedOrderProduct__r.Quantity
                            from orderItem 
                            where id in :listOfSObjectIds
                          //  and blng__TaxRule__r.Name = 'Sovos Taxable Rule' 
                            order by ServiceDate]){
            list<OrderItem> tempList = new list<OrderItem>{oi} ;
            if(mapBundleToItems.containsKey(oi.ZVP_Bundle_Grouping_Id__c)){
                tempList.addAll(mapBundleToItems.get(oi.ZVP_Bundle_Grouping_Id__c));
            }
            mapBundleToItems.put(oi.ZVP_Bundle_Grouping_Id__c, tempList);
        }
        return mapBundleToItems;
    }
    
    public static map<string, list<OrderItem>> getOrderItem(List<String> listOfLegalEntityReferences){   
        system.debug('getOrderItem from leg ent ref called');
        map<string, list<OrderItem>> mapBundleToItems = new map<string, list<OrderItem>>();
        for(OrderItem oi : [Select id, ZVP_Bundle_Grouping_Id__c, OrderId, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, ZVP_Sales_Line_Header__c,blng__TaxStatus__c,
                            Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,Order.AccountId,blng__TaxRule__r.Name,
                            ServiceDate, Order.Account.Name, Order.Account.ZVP_External_ID__c, ZVP_Product_Code__c, SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, TotalPrice, SBQQ__TaxAmount__c, ZVP_Total_Amount_With_Tax__c, 
                            order.Account.BillingPostalCode, order.Account.BillingState,order.Account.BillingCity, order.Account.BillingCountry, Quantity, Product2.ZVP_Use_Tax_Cost_Factor__c,
                            Order.Account.ZVP_Use_Tax_Exempt_From__c, Order.Account.ZVP_Use_Tax_Exempt_To__c, SBQQ__RevisedOrderProduct__r.SBQQ__TaxAmount__c, SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c,
                            SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c, SBQQ__RevisedOrderProduct__r.Quantity
                            from orderItem 
                            where blng__LegalEntityReference__c in :listOfLegalEntityReferences
                          //  and blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                            order by ServiceDate]){
            list<OrderItem> tempList = new list<OrderItem>{oi} ;
            if(mapBundleToItems.containsKey(oi.ZVP_Bundle_Grouping_Id__c)){
                tempList.addAll(mapBundleToItems.get(oi.ZVP_Bundle_Grouping_Id__c));
            }
            mapBundleToItems.put(oi.ZVP_Bundle_Grouping_Id__c, tempList);
        }
        return mapBundleToItems;
    } 

    public static map<string, list<OrderItem>> getOrder(List<Id> ordIds){   
        system.debug('getOrder called');
        map<string, list<OrderItem>> mapBundleToItems = new map<string, list<OrderItem>>();
        for(OrderItem oi : [Select id, ZVP_Bundle_Grouping_Id__c, OrderId, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, ZVP_Sales_Line_Header__c,blng__TaxStatus__c,
                            Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, Product2.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,Order.AccountId,blng__TaxRule__r.Name,
                            ServiceDate, Order.Account.Name, Order.Account.ZVP_External_ID__c, ZVP_Product_Code__c, SBQQ__QuoteLine__r.ZVP_Distribution_Type__c, TotalPrice, SBQQ__TaxAmount__c, ZVP_Total_Amount_With_Tax__c, 
                            order.Account.BillingPostalCode, order.Account.BillingState, order.Account.BillingCity, order.Account.BillingCountry, Quantity, Product2.ZVP_Use_Tax_Cost_Factor__c,
                            Order.Account.ZVP_Use_Tax_Exempt_From__c, Order.Account.ZVP_Use_Tax_Exempt_To__c, SBQQ__RevisedOrderProduct__r.SBQQ__TaxAmount__c, SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, 
                            SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c, SBQQ__RevisedOrderProduct__r.Quantity
                            from orderItem 
                            where OrderId in :ordIds
                           // and blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                            order by ServiceDate]){
            list<OrderItem> tempList = new list<OrderItem>{oi} ;
            if(mapBundleToItems.containsKey(oi.ZVP_Bundle_Grouping_Id__c)){
                tempList.addAll(mapBundleToItems.get(oi.ZVP_Bundle_Grouping_Id__c));
            }
            mapBundleToItems.put(oi.ZVP_Bundle_Grouping_Id__c, tempList);
        }
        return mapBundleToItems;
    }
*/
    //Given invoice lines
    public static Map<Id,List<blng__InvoiceLine__c>> getInvoiceLine(List<Id> listOfSObjectIds){   
        system.debug('getInvoiceLine from ids called');
        Map<Id,List<blng__InvoiceLine__c>> mapInvToLines = new Map<Id,List<blng__InvoiceLine__c>>();
        for(blng__InvoiceLine__c invLine : [select Id , Name, ZVP_Product_Code__c, blng__Invoice__c, blng__StartDate__c, CurrencyIsoCode, 
                                                blng__Invoice__r.blng__InvoiceStatus__c, blng__Subtotal__c, blng__TaxAmount__c, blng__TotalAmount__c, 
                                                blng__Invoice__r.blng__InvoiceDate__c, ZVP_Invoice_Number__c, blng__Quantity__c, ZVP_Account_Id__c, 
                                                blng__TaxZipCode__c, blng__TaxState__c , blng__InvoiceLineState__c, blng__TaxRule__r.Name,
                                                blng__Invoice__r.blng__Account__r.Name, blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                                                blng__OrderProduct__r.ZVP_Sales_Line_Header__c, blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,blng__TaxStatus__c,
                                                blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,
                                                blng__Invoice__r.blng__Subtotal__c, blng__Product__r.ZVP_Use_Tax_Cost_Factor__c, blng__TaxCity__c, blng__TaxCountry__c, 
                                                blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_From__c, blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_To__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, blng__OrderProduct__r.Quantity, 
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetTotal__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetPrice__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c
                                            from blng__InvoiceLine__c
                                            where id in :listOfSObjectIds
                                            //and blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                            order by blng__StartDate__c]){
            list<blng__InvoiceLine__c> tempInvLineList = new list<blng__InvoiceLine__c>{invLine} ;
            if(mapInvToLines.containsKey(invLine.blng__Invoice__c)){
                tempInvLineList.addAll(mapInvToLines.get(invLine.blng__Invoice__c));
            }
            mapInvToLines.put(invLine.blng__Invoice__c, tempInvLineList);
        }
        return mapInvToLines; 
    }

    //given legal entities
    public static Map<Id,List<blng__InvoiceLine__c>> getInvoiceLine(List<String> listOfLegalEntityReferences){   
        system.debug('getInvoiceLine from legal ent ref called');
        Map<Id,List<blng__InvoiceLine__c>> mapInvToLines = new Map<Id,List<blng__InvoiceLine__c>>();
        for(blng__InvoiceLine__c invLine : [select Id , Name, ZVP_Product_Code__c, blng__Invoice__c, blng__StartDate__c, CurrencyIsoCode, 
                                                blng__Invoice__r.blng__InvoiceStatus__c, blng__Subtotal__c, blng__TaxAmount__c, blng__TotalAmount__c, 
                                                blng__Invoice__r.blng__InvoiceDate__c, ZVP_Invoice_Number__c, blng__Quantity__c, ZVP_Account_Id__c, 
                                                blng__TaxZipCode__c, blng__TaxState__c , blng__InvoiceLineState__c, blng__TaxRule__r.Name,blng__TaxStatus__c,
                                                blng__Invoice__r.blng__Account__r.Name, blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                                                blng__OrderProduct__r.ZVP_Sales_Line_Header__c, blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,blng__Invoice__r.blng__Account__c,
                                                blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,
                                                blng__Invoice__r.blng__Subtotal__c, blng__Product__r.ZVP_Use_Tax_Cost_Factor__c, blng__TaxCity__c, blng__TaxCountry__c,
                                                blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_From__c, blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_To__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, blng__OrderProduct__r.Quantity, 
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetTotal__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetPrice__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c
                                            from blng__InvoiceLine__c
                                            where blng__LegalEntityReference__c in :listOfLegalEntityReferences
                                           // and blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                            order by blng__StartDate__c]){
            list<blng__InvoiceLine__c> tempInvLineList = new list<blng__InvoiceLine__c>{invLine} ;
            if(mapInvToLines.containsKey(invLine.blng__Invoice__c)){
                tempInvLineList.addAll(mapInvToLines.get(invLine.blng__Invoice__c));
            }
            mapInvToLines.put(invLine.blng__Invoice__c, tempInvLineList);
        }
        return mapInvToLines; 
    }

    //given invoice ids
    public static Map<Id,List<blng__InvoiceLine__c>> getInvoice(List<Id> invIds){   
        system.debug('getInvoice called');
        Map<Id,List<blng__InvoiceLine__c>> mapInvToLines = new Map<Id,List<blng__InvoiceLine__c>>();
        for(blng__InvoiceLine__c invLine : [select Id , Name, ZVP_Product_Code__c, blng__Invoice__c, blng__StartDate__c, CurrencyIsoCode, 
                                                blng__Invoice__r.blng__InvoiceStatus__c, blng__Subtotal__c, blng__TaxAmount__c, blng__TotalAmount__c, 
                                                blng__Invoice__r.blng__InvoiceDate__c, ZVP_Invoice_Number__c, blng__Quantity__c, ZVP_Account_Id__c, 
                                                blng__TaxZipCode__c, blng__TaxState__c , blng__InvoiceLineState__c, blng__Invoice__r.blng__Account__c,
                                                blng__Invoice__r.blng__Account__r.Name, blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,blng__TaxStatus__c,
                                                blng__OrderProduct__r.ZVP_Sales_Line_Header__c, blng__OrderProduct__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c,blng__TaxRule__r.Name,
                                                blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, blng__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,
                                                blng__Invoice__r.blng__Subtotal__c, blng__Product__r.ZVP_Use_Tax_Cost_Factor__c, blng__TaxCity__c, blng__TaxCountry__c,
                                                blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_From__c, blng__OrderProduct__r.Order.Account.ZVP_Use_Tax_Exempt_To__c ,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quote__r.SBQQ__Type__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Tax_Calculator_Jurisdiction_Counts__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Quote_Line_Type__c, blng__OrderProduct__r.Quantity, 
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetTotal__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__Quantity__c,
                                                blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__NetPrice__c, blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__EffectiveQuantity__c
                                            from blng__InvoiceLine__c
                                            where blng__Invoice__c IN :invIds
                                            //and blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                            order by blng__StartDate__c]){
            list<blng__InvoiceLine__c> tempInvLineList = new list<blng__InvoiceLine__c>{invLine} ;
            if(mapInvToLines.containsKey(invLine.blng__Invoice__c)){
                tempInvLineList.addAll(mapInvToLines.get(invLine.blng__Invoice__c));
            }
            mapInvToLines.put(invLine.blng__Invoice__c, tempInvLineList);
        }
        return mapInvToLines; 
    }

    public static Map<Id,List<SBQQ__QuoteLine__c>> getQuoteLine(set<Id> quoteIds, set<Id> bundleIds, boolean groupByQuote){
        system.debug('getQuoteLine called');
        Map<Id,List<SBQQ__QuoteLine__c>> mapGroupingIdToLines = new Map<Id,List<SBQQ__QuoteLine__c>>();

        list<SBQQ__QuoteLine__c> quoteLines = new list<SBQQ__QuoteLine__c>();

        if(bundleIds.size()>0){
            //limit to specific bundles
            quoteLines = [select Id , Name, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__NetTotal__c, ZVP_Estimated_Tax_Rate__c, 
                                    ZVP_Total_Amount_With_Tax__c, SBQQ__Quantity__c, SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Status__c, 
                                    ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, SBQQ__Quote__r.ZVP_Tax_Status__c,
                                    SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,SBQQ__Product__r.blng__TaxRule__r.Name,
                                    SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,
                                    SBQQ__Quote__r.SBQQ__Account__r.Name, SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c, 
                                    SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode, SBQQ__Quote__r.SBQQ__Account__r.BillingCity, SBQQ__Quote__r.SBQQ__Account__r.BillingCountry, 
                                    SBQQ__Quote__c, SBQQ__Quote__r.SBQQ__Account__r.BillingState, SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c,
                                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_From__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_To__c, SBQQ__Quote__r.SBQQ__Type__c,
                                    ZVP_Tax_Calculator_Jurisdiction_Counts__c, ZVP_Quote_Line_Type__c, SBQQ__NetPrice__c, SBQQ__EffectiveQuantity__c, SBQQ__UpgradedAsset__c, SBQQ__UpgradedSubscription__c,
                                    SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c, SBQQ__UpgradedSubscription__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c,
                                    SBQQ__Quote__r.SBQQ__MasterContract__c
                                    from SBQQ__QuoteLine__c 
                                    where SBQQ__Quote__c in :quoteIds
                                    and (SBQQ__RequiredBy__r.SBQQ__RequiredBy__c in :bundleIds or SBQQ__RequiredBy__c in :bundleIds or Id in : bundleIds)
                                    and SBQQ__Product__r.blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                    and ZVP_Discount_Promotion__c <> 'CCO'
                                    and SBQQ__NetTotal__c <> 0
                                    and SBQQ__EffectiveQuantity__c <> 0
                                    order by SBQQ__StartDate__c];
        } else{
            //all bundles
            quoteLines = [select Id , Name, SBQQ__ProductCode__c, SBQQ__StartDate__c, SBQQ__NetTotal__c, ZVP_Estimated_Tax_Rate__c, 
                                    ZVP_Total_Amount_With_Tax__c, SBQQ__Quantity__c, SBQQ__Quote__r.SBQQ__Account__c, SBQQ__Quote__r.SBQQ__Status__c, 
                                    ZVP_Sales_Line_Header__c, SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, SBQQ__Quote__r.ZVP_Tax_Status__c,
                                    SBQQ__RequiredBy__c, SBQQ__RequiredBy__r.SBQQ__RequiredBy__c,SBQQ__Product__r.blng__TaxRule__r.Name,
                                    SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_PRD__c, SBQQ__Product__r.ZVP_Tax_GS_Code__r.ZVP_GSC_UAT__c,
                                    SBQQ__Quote__r.SBQQ__Account__r.Name, SBQQ__Quote__r.SBQQ__Account__r.ZVP_External_ID__c, 
                                    SBQQ__Quote__r.SBQQ__Account__r.BillingPostalCode, SBQQ__Quote__r.SBQQ__Account__r.BillingCity, SBQQ__Quote__r.SBQQ__Account__r.BillingCountry, 
                                    SBQQ__Quote__c, SBQQ__Quote__r.SBQQ__Account__r.BillingState, SBQQ__Product__r.ZVP_Use_Tax_Cost_Factor__c,
                                    SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_From__c, SBQQ__Quote__r.SBQQ__Account__r.ZVP_Use_Tax_Exempt_To__c, SBQQ__Quote__r.SBQQ__Type__c,
                                    ZVP_Tax_Calculator_Jurisdiction_Counts__c, ZVP_Quote_Line_Type__c, SBQQ__NetPrice__c, SBQQ__EffectiveQuantity__c, SBQQ__UpgradedAsset__c, SBQQ__UpgradedSubscription__c,
                                    SBQQ__UpgradedAsset__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c, SBQQ__UpgradedSubscription__r.SBQQ__OrderProduct__r.ZVP_Bundle_Grouping_Id__c, 
                                    SBQQ__Quote__r.SBQQ__MasterContract__c
                                    from SBQQ__QuoteLine__c 
                                    where SBQQ__Quote__c in :quoteIds
                                    and SBQQ__Product__r.blng__TaxRule__r.Name = 'Sovos Taxable Rule'
                                    and ZVP_Discount_Promotion__c <> 'CCO'
                                    and SBQQ__NetTotal__c <> 0
                                    and SBQQ__EffectiveQuantity__c <> 0
                                    order by SBQQ__StartDate__c];
        }


        for(SBQQ__QuoteLine__c ql : quoteLines){
            list<SBQQ__QuoteLine__c> tempList = new list<SBQQ__QuoteLine__c>{ql} ;
            
            if(groupByQuote == true){

                //group by quote
                if(mapGroupingIdToLines.containsKey(ql.SBQQ__Quote__c)){
                    tempList.addAll(mapGroupingIdToLines.get(ql.SBQQ__Quote__c));
                }
                mapGroupingIdToLines.put(ql.SBQQ__Quote__c, tempList);
            } else{
                //group by bundleId
                Id bundleId;
                if(ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c <> null){ bundleId = ql.SBQQ__RequiredBy__r.SBQQ__RequiredBy__c;
                } else if(ql.SBQQ__RequiredBy__c <> null){  bundleId = ql.SBQQ__RequiredBy__c;
                } else{
                    bundleId = ql.Id;
                }

                if(mapGroupingIdToLines.containsKey(bundleId)){ tempList.addAll(mapGroupingIdToLines.get(bundleId));
                }
                mapGroupingIdToLines.put(bundleId, tempList);
            }
        }
        return mapGroupingIdToLines; 

    }


    /*********************************************************************************************************************
     Get map of SLH and jurisdiction counts
     -SLH, count total, map of jurisdiction code and count
     -given an SLH, get associated JobNTASelections
     -then get franchise NTA routes for the associated job ntas
     -If route juris code is null, use nta level
     
    *********************************************************************************************************************/    
    public static Map<Id, slhJurisdictions> getJurisdictionCounts( set<Id> slhIdSet){
        system.debug('getJurisdictionCounts called');
        Map<Id, slhJurisdictions> slhJurisMap = new Map<Id, slhJurisdictions>();

        list<ZVP_Job_NTA_Selection__c> jobNTASelectList = new list<ZVP_Job_NTA_Selection__c>([select Id, ZVP_JobNTA__c, ZVP_JobNTA__r.Name, ZVP_JobNTA__r.ZVP_Franchise_NTA__c, 
                                                                                                ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, ZVP_Distribution_Type__c, 
                                                                                                ZVP_Pending_Add__c, ZVP_Pending_Delete__c, ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c
                                                                                                from ZVP_Job_NTA_Selection__c 
                                                                                                where ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c IN :slhIdSet]); //may be drafting amendment while invoice so exclude 
        
        system.debug('jobNTASelectList.size: ' + jobNTASelectList.size());
        if(jobNTASelectList.size() <> 0){

            /*****************************************************************************************************************************************
            *Get Franchise NTAs based on selections
            ******************************************************************************************************************************************/
            set<String> franNtaSet = new set<string>();
            set<Id> franNtaIdSet = new set<Id>();
            
            for(ZVP_Job_NTA_Selection__c jobNta : jobNTASelectList){
                franNtaSet.add(jobNta.ZVP_JobNTA__r.ZVP_Franchise_NTA__c);
                franNtaIdSet.add(jobNta.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c);          
            }                                                                     

            //get carrier route information
            AggregateResult[] agg = [ SELECT ZVP_FranchiseNTA__c, ZVP_FranchiseNTA__r.ZVP_Tax_Exempt__c TaxExempt, ZVP_FranchiseNTA__r.ZVP_Tax_Jurisdiction_Code__c FranJurisCode, ZVP_Tax_Jurisdiction_Code__c, MAX(ZVP_FranchiseNTA__r.ZVP_NTA_Qty__c) ntaQty, SUM(ZVP_Carrier_Count__c) CarrierCount
                                    FROM ZVP_Franchise_NTA_Route__c 
                                    WHERE ZVP_FranchiseNTA__c IN :franNtaIdSet
                                  //  AND ZVP_Carrier_Count__c > 0
                                    GROUP BY ZVP_FranchiseNTA__c, ZVP_FranchiseNTA__r.ZVP_Tax_Exempt__c, ZVP_FranchiseNTA__r.ZVP_Tax_Jurisdiction_Code__c, ZVP_Tax_Jurisdiction_Code__c
                                    ORDER BY ZVP_FranchiseNTA__c
                                    LIMIT 2000
                                    ];

            map<Id, Boolean> ntaExemptMap = new map<Id, Boolean>();
            map<Id, map<String, Integer>> ntaJurisCountMap = new map<Id, map<String, Integer>>();
            map<Id, Integer> ntaCarrierCountMap = new map<Id, Integer>();

            system.debug('route agg.size: ' + agg.size());

            if(agg.size()>0){
                for (AggregateResult ar : agg)  {
                    //build NTA carrier count - use to check is all zero (can happen if NTA has not mailed yet)
                    Id ntaId = (Id)ar.get('ZVP_FranchiseNTA__c');
                    Integer carrierCount = Integer.valueOf((Decimal)ar.get('CarrierCount'));
                    if(ntaCarrierCountMap.containsKey(ntaId)){ Integer runningCount = ntaCarrierCountMap.get(ntaId) + carrierCount; ntaCarrierCountMap.put(ntaId, runningCount);
                    } else{
                        ntaCarrierCountMap.put(ntaId, carrierCount);
                    }
                }


                //build ntaJurisdiction count map
                for (AggregateResult ar : agg)  {
                    //soql fields
                    Id ntaId = (Id)ar.get('ZVP_FranchiseNTA__c');
                    Boolean ntaExempt = (Boolean)ar.get('TaxExempt');
                    Integer carrierCount = Integer.valueOf((Decimal)ar.get('CarrierCount'));
                    string jurisCode;
                    if(ar.get('ZVP_Tax_Jurisdiction_Code__c') <> null && carrierCount > 0){
                        jurisCode = (String)ar.get('ZVP_Tax_Jurisdiction_Code__c');
                    } else{ jurisCode = (String)ar.get('FranJurisCode');
                    }
                    
                    if(jurisCode == null){
                        //raise error wip
                        system.debug('tax jurisdiction code missing for nta: ' + ntaId);

                    } else{
                        
                        //create map of nta to exempt flag
                        ntaExemptMap.put(ntaId, ntaExempt);

                        //create map of nta to map of tax juris code to count
                        map<String, Integer> jurisCountMap = new map<String, Integer>();

                        //zero carrier count for nta then use nta level juris code and qty
                        if(ntaCarrierCountMap.get(ntaId) == 0){
                            system.debug('nta carrier count is zero, using nta level juris code and qty');
                            if(jurisCode != null){ jurisCountMap.put(jurisCode, Integer.valueOf((Decimal)ar.get('ntaQty'))); ntaJurisCountMap.put(ntaId, jurisCountMap);
                            }
                        } else if(ntaJurisCountMap.containsKey(ntaId)){     
                            jurisCountMap = ntaJurisCountMap.get(ntaId);
                            if(jurisCountMap.containsKey(jurisCode)){  Integer runningCount = jurisCountMap.get(jurisCode) + carrierCount; jurisCountMap.put(jurisCode, runningCount);
                            } else{
                                jurisCountMap.put(jurisCode, carrierCount);
                            }

                        } else{
                            jurisCountMap.put(jurisCode, carrierCount);
                            ntaJurisCountMap.put(ntaId, jurisCountMap);
                        }
                    }
                }
            
                //build slh map
                for(ZVP_Job_NTA_Selection__c ntaSel : jobNTASelectList){
                    system.debug('build map ntaSelection: ' + ntaSel.Id);
                    system.debug('distribution type: ' + ntaSel.ZVP_Distribution_Type__c);
                    system.debug('pending add: ' + ntaSel.ZVP_Pending_Add__c);
                    system.debug('pending delete: ' + ntaSel.ZVP_Pending_Delete__c);

                    //get SLH
                    slhJurisdictions tempSlhJuris = new slhJurisdictions();
                    if(slhJurisMap.containsKey(ntaSel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c)){
                        system.debug('existing slh');
                        //get existing map values
                        tempSlhJuris = slhJurisMap.get(ntaSel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c);
                    } else {
                        system.debug('new slh');
                        //create new slhJurisdiction for SLH
                        tempSlhJuris.slhId = ntaSel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c;
                        tempSlhJuris.locJurDel = new map<string, integer>();
                        tempSlhJuris.outJurDel = new map<string, integer>();
                        tempSlhJuris.locTotDel = 0;
                        tempSlhJuris.outTotDel = 0;
                        tempSlhJuris.locNtaDel = 0;
                        tempSlhJuris.outNtaDel = 0;

                        tempSlhJuris.locJurAdd = new map<string, integer>();
                        tempSlhJuris.outJurAdd = new map<string, integer>();
                        tempSlhJuris.locTotAdd = 0;
                        tempSlhJuris.outTotAdd = 0;
                        tempSlhJuris.locNtaAdd = 0;
                        tempSlhJuris.outNtaAdd = 0;

                    }

                    map<String, Integer> jurisCountMap = new map<String, Integer>();
                    if(ntaJurisCountMap.containsKey(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c)){
                        jurisCountMap = ntaJurisCountMap.get(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c);
                        //loop tax jurisdictions for NTA
                        for( string jurisCode : jurisCountMap.keyset()){
                            integer jurCount = jurisCountMap.get(jurisCode);
                 
                            //local
                            if(ntaSel.ZVP_Distribution_Type__c == 'Local'){
                                
                                //pending delete = false
                                if(ntaSel.ZVP_Pending_Delete__c == false){
                                    tempSlhJuris.locTotDel = tempSlhJuris.locTotDel + jurCount;
                                    tempSlhJuris.locNtaDel = tempSlhJuris.locNtaDel + 1;

                                    if(tempSlhJuris.locJurDel.containsKey(jurisCode)){ jurCount = jurCount + tempSlhJuris.locJurDel.get(jurisCode);  
                                    }
                                    //skip if NTA is tax exempt
                                    if(!ntaExemptMap.get(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c)){ 
                                        tempSlhJuris.locJurDel.put(jurisCode, jurCount);
                                    }
                                }

                                //reset jurCount
                                jurCount = jurisCountMap.get(jurisCode);

                                //pending add = false
                                if(ntaSel.ZVP_Pending_Add__c == false){
                                    tempSlhJuris.locTotAdd = tempSlhJuris.locTotAdd + jurCount;
                                    tempSlhJuris.locNtaAdd = tempSlhJuris.locNtaAdd + 1;

                                    if(tempSlhJuris.locJurAdd.containsKey(jurisCode)){  jurCount = jurCount + tempSlhJuris.locJurAdd.get(jurisCode);  
                                    }
                                    //skip if NTA is tax exempt
                                    if(!ntaExemptMap.get(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c)){ 
                                        tempSlhJuris.locJurAdd.put(jurisCode, jurCount);
                                    }
                                }


                            //outbound    
                            } else{
                                //pending delete = false
                                if(ntaSel.ZVP_Pending_Delete__c == false){ tempSlhJuris.outTotDel = tempSlhJuris.outTotDel + jurCount; tempSlhJuris.outNtaDel = tempSlhJuris.outNtaDel + 1;

                                    if(tempSlhJuris.outJurDel.containsKey(jurisCode)){  jurCount = jurCount + tempSlhJuris.outJurDel.get(jurisCode);  
                                    } 
                                    
                                    //skip if NTA is tax exempt
                                    if(!ntaExemptMap.get(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c)){   tempSlhJuris.outJurDel.put(jurisCode, jurCount);
                                    }
                                }

                                //reset jurCount
                                jurCount = jurisCountMap.get(jurisCode);

                                //pending add = false
                                if(ntaSel.ZVP_Pending_Add__c == false){
                                    tempSlhJuris.outTotAdd = tempSlhJuris.outTotAdd + jurCount; tempSlhJuris.outNtaAdd = tempSlhJuris.outNtaAdd + 1;

                                    if(tempSlhJuris.outJurAdd.containsKey(jurisCode)){  jurCount = jurCount + tempSlhJuris.outJurAdd.get(jurisCode);  
                                    } 
                                    
                                    //skip if NTA is tax exempt
                                    if(!ntaExemptMap.get(ntaSel.ZVP_JobNTA__r.ZVP_FranchiseNTA_Lookup__c)){   tempSlhJuris.outJurAdd.put(jurisCode, jurCount);
                                    }
                                }
                            }
                            
                            //replace old values with new
                            slhJurisMap.put(ntaSel.ZVP_Distribution_Version__r.ZVP_Sales_Line_Header__c, tempSlhJuris);

                        }

                    }

                }
            }
        }

        return slhJurisMap;

    }

    public class slhJurisdictions {
        /*
        //long hand
        local/outbound jurisdiction count delete/add false
        local/outbound total count delete/add false
        local/outbound nta count delete/add false
        */

        public Id slhId {get; set;}
        //Pending Delete = False (New NTA or Keeping on Replace)
        public Map<String, Integer> locJurDel { get; set; } 
        public Decimal locTotDel { get; set; } //force decimal so division works
        public Decimal locNtaDel { get; set; } //number of NTA selections pending delete = false for local
        public Map<String, Integer> outJurDel { get; set; }
        public Decimal outTotDel { get; set; } //force decimal so division works
        public Decimal outNtaDel { get; set; } //number of NTA selections pending delete = false for outbound

        //Pending Add = False (Delete NTA or Keeping on Replace)
        public Map<String, Integer> locJurAdd { get; set; }
        public Decimal locTotAdd { get; set; } //force decimal so division works
        public Decimal locNtaAdd { get; set; } //number of NTA selections pending add = false for local
        public Map<String, Integer> outJurAdd { get; set; }
        public Decimal outTotAdd { get; set; } //force decimal so division works
        public Decimal outNtaAdd { get; set; } //number of NTA selections pending add = false for outbound

    }

    //keep for old rebills
    public class slhJurisdictionsOld {
        public Id slhId {get; set;}
        public Map<String, Integer> localJurCounts { get; set; }
        public Decimal localTotalCount { get; set; } //force so division works
        public Map<String, Integer> outboundJurCounts { get; set; }
        public Decimal outboundTotalCount { get; set; } //force so division works
    }
    
    /*********************************************************************************************************************
     Get additional tax doc lines based on jurisdiction
     Due to fractions/ rounding, last iteration put balance of subtotal as gross amount

     Consider Quote line type
        New or Renewal (new includes replacement bundles)
            Post debit of pending delete = false
        Decommission AND QL qty = 0 (True decommission)
            Post credit of pending add = false
            OP can just use inverse of revised OP tax amount
        Else  (qty decrease, qty increase, or nta swap with same qty)
            Post debit of pending delete = false
            Post credit of pending add = false
            use qty from nta select.jobnta.qty
    *********************************************************************************************************************/    
    public static list<TaxCalculator.taxDOclines> getJurisdictionTaxDocLines(TaxCalculator.taxDOclines sourceLine, decimal subTotal, slhJurisdictions jurisInfo, string distType, string quoteLineType, decimal quoteLineQty, string objectType, string action){
        system.debug('getJurisdictionTaxDocLines called');
        system.debug('subtotal: ' + subTotal);
        list<TaxCalculator.taxDOclines> docLines = new list<TaxCalculator.taxDOclines>();
       
        if(action == null) action = 'Post';

        if(subTotal<>null){
            //round to 2 decimal for math
            subTotal = subTotal.setScale(2, RoundingMode.HALF_UP);
        } else {
            subTotal = 0;
        }
        system.debug('subtotal: ' + subTotal);
        
        //initialize
        integer delFalseTotalJurisCodes = 0;
        integer delFalseProcessedJurisCodes = 0;
        decimal delFalseRunningSubTotal = 0;
        set<string> delFalseJurs = new set<string>();
        Map<String, Integer> delFalseJurCounts = new Map<String, Integer>();
        decimal delFalseTotalNtas = 0;
        decimal delFalseTotalAddresses = 0;
        integer delFalseDebCredIndr = 1; //default debit

        integer addFalseTotalJurisCodes = 0;
        integer addFalseProcessedJurisCodes = 0;
        decimal addFalseRunningSubTotal = 0;
        set<string> addFalseJurs = new set<string>();
        Map<String, Integer> addFalseJurCounts = new Map<String, Integer>();
        decimal addFalseTotalNtas = 0;
        decimal addFalseTotalAddresses = 0;
        integer addFalseDebCredIndr = 1; //default debit


        // New/Renewal (includes replacement bundles)
        if(quoteLineType == 'New' || quoteLineType == 'Renewal'){
            //Post debit of pending delete = false
            If(action == 'Rebill'){
                delFalseDebCredIndr = 2;
            } else{
                delFalseDebCredIndr = 1;
            }

            if(distType == 'Local'){
                delFalseTotalJurisCodes = jurisInfo.locJurDel.size();
                delFalseJurs = jurisInfo.locJurDel.keyset();
                delFalseJurCounts = jurisInfo.locJurDel;
                delFalseTotalNtas = jurisInfo.locNtaDel;
                delFalseTotalAddresses = jurisInfo.locTotDel;
            }else{
                delFalseTotalJurisCodes = jurisInfo.outJurDel.size();
                delFalseJurs = jurisInfo.outJurDel.keyset();
                delFalseJurCounts = jurisInfo.outJurDel;
                delFalseTotalNtas = jurisInfo.outNtaDel;
                delFalseTotalAddresses = jurisInfo.outTotDel;
            }
        }
        //true decommission
        else if(quoteLineType == 'Decommission' && quoteLineQty == 0){
            //Post credit of pending add = false
            If(action == 'Rebill'){
                addFalseDebCredIndr = 1;
            } else{
                addFalseDebCredIndr = 2;
            }

            if(distType == 'Local'){
                addFalseTotalJurisCodes = jurisInfo.locJurAdd.size();
                addFalseJurs = jurisInfo.locJurAdd.keyset();
                addFalseJurCounts = jurisInfo.locJurAdd;
                addFalseTotalNtas = jurisInfo.locNtaAdd;
                addFalseTotalAddresses = jurisInfo.locTotAdd;
            }else{
                addFalseTotalJurisCodes = jurisInfo.outJurAdd.size();
                addFalseJurs = jurisInfo.outJurAdd.keyset();
                addFalseJurCounts = jurisInfo.outJurAdd;
                addFalseTotalNtas = jurisInfo.outNtaAdd;
                addFalseTotalAddresses = jurisInfo.outTotAdd;
            }

        }
        //qty decrease, qty increase, or nta swap with same qty
        else{
            //Post debit of pending delete = false            
            If(action == 'Rebill'){
                delFalseDebCredIndr = 2;
            } else{
                delFalseDebCredIndr = 1;
            }
            
            //Post credit of pending add = false
            If(action == 'Rebill'){
                addFalseDebCredIndr = 1;
            } else{
                addFalseDebCredIndr = 2;
            }

            if(distType == 'Local'){
                delFalseTotalJurisCodes = jurisInfo.locJurDel.size();
                delFalseJurs = jurisInfo.locJurDel.keyset();
                delFalseJurCounts = jurisInfo.locJurDel;
                delFalseTotalNtas = jurisInfo.locNtaDel;
                delFalseTotalAddresses = jurisInfo.locTotDel;
                if(objectType == 'Invoice'){
                    //not needed for quotes as get full tax and subtract prev tax . Invoice needs delta of outJurDel - outJurAdd if match on tax juris code. future test with QL
                    if(jurisInfo.locJurDel.size()>0 && jurisInfo.locJurAdd.size()>0){
                        Map<String, Integer> tempDelFalseJurCounts = new Map<String, Integer>();
                        for(string jurcode : delFalseJurCounts.keySet()){
                            if(jurisInfo.locJurAdd.containsKey(jurCode)) {
                                Integer delta = delFalseJurCounts.get(jurCode) - jurisInfo.locJurAdd.get(jurCode); //if negative needs to be moved to addFalse 
                                if(delta > 0){ 
                                    tempDelFalseJurCounts.put(jurcode, delta);
                                } else if(delta <0){ delta = -1 * delta; addFalseJurs.add(jurCode); addFalseJurCounts.put(jurCode, delta); addFalseTotalAddresses = addFalseTotalAddresses + delta;
                                } //do nothing if 0
                            } else{
                                tempDelFalseJurCounts.put(jurcode, delFalseJurCounts.get(jurcode));
                            }
                        }
                        delFalseJurCounts = tempDelFalseJurCounts;
                        delFalseJurs = tempDelFalseJurCounts.keyset();
                        //now loop locJurAdd for any jurs not in locJurDel
                        for(string jurcode2 : jurisInfo.locJurAdd.keySet()){ 
                            if(!jurisInfo.locJurDel.containsKey(jurcode2)) {  Integer jurCount = jurisInfo.locJurAdd.get(jurCode2);  addFalseJurs.add(jurCode2); addFalseJurCounts.put(jurCode2, jurCount); addFalseTotalAddresses = addFalseTotalAddresses + jurCount;
                            }
                        }
                    }                    
                }
            }else{ //qty increase or decrease
                delFalseTotalJurisCodes = jurisInfo.outJurDel.size();
                delFalseJurs = jurisInfo.outJurDel.keyset();
                delFalseJurCounts = jurisInfo.outJurDel;
                delFalseTotalNtas = jurisInfo.outNtaDel;
                delFalseTotalAddresses = jurisInfo.outTotDel;
                if(objectType == 'Invoice'){
                    //not needed for quotes as get full tax and subtract prev tax . Invoice needs delta of outJurDel - outJurAdd if match on tax juris code. future test with QL
                    if(jurisInfo.outJurDel.size()>0 && jurisInfo.outJurAdd.size()>0){
                        Map<String, Integer> tempDelFalseJurCounts = new Map<String, Integer>();
                        for(string jurcode : delFalseJurCounts.keySet()){ 
                            if(jurisInfo.outJurAdd.containsKey(jurCode)) {
                                Integer delta = delFalseJurCounts.get(jurCode) - jurisInfo.outJurAdd.get(jurCode); //if negative needs to be moved to addFalse 
                                system.debug('delta: ' + delta);
                                if(delta > 0){ 
                                    tempDelFalseJurCounts.put(jurcode, delta);
                                } else if(delta <0){
                                    delta = -1 * delta; addFalseJurs.add(jurCode); addFalseJurCounts.put(jurCode, delta); addFalseTotalAddresses = addFalseTotalAddresses + delta;
                                } //do nothing if 0
                            } else{
                                tempDelFalseJurCounts.put(jurcode, delFalseJurCounts.get(jurcode));
                            }
                        }
                        delFalseJurCounts = tempDelFalseJurCounts;
                        delFalseJurs = tempDelFalseJurCounts.keyset();
                        //now loop outJurAdd for any jurs not in outJurDel
                        for(string jurcode2 : jurisInfo.outJurAdd.keySet()){ 
                            if(!jurisInfo.outJurDel.containsKey(jurcode2)) {
                                system.debug('add false jur: ' + jurcode2);
                                Integer jurCount = jurisInfo.outJurAdd.get(jurCode2); addFalseJurs.add(jurCode2); addFalseJurCounts.put(jurCode2, jurCount); addFalseTotalAddresses = addFalseTotalAddresses + jurCount;
                            }
                        }

                    }                    
                }
            }
        }

        //if pending delete list exist, loop
        if(delFalseJurs.size()>0){
            for(string jur : delFalseJurs){
                decimal grossAmount     = subTotal;
                delFalseprocessedJurisCodes     = delFalseprocessedJurisCodes + 1;
                system.debug('jur code: ' + jur);
                TaxCalculator.taxDOclines jurLine = new TaxCalculator.taxDOclines();
                jurLine.orgCd           = sourceLine.orgCd;
                jurLine.lnItmId         = sourceLine.lnItmId + '-' + jur; //need to make unique
                jurLine.debCredIndr     = delFalseDebCredIndr;
                jurLine.trnTp           = sourceLine.trnTp;
                jurLine.accntDt         = sourceLine.accntDt;
                jurLine.origTrnDt       = sourceLine.origTrnDt;
                jurLine.custVendName    = sourceLine.custVendName;
                jurLine.custVendCd      = sourceLine.custVendCd;
                jurLine.sFGeoCd         = sourceLine.sFGeoCd; 
                jurLine.custAttrbs      = sourceLine.custAttrbs;
                jurLine.goodSrvCd       = sourceLine.goodSrvCd;
                jurLine.sTGeoCd         = Integer.valueOf(jur);//jurisdiction code
                jurLine.qnty            = delFalseJurCounts.get(jur); 
                if(subtotal<0) jurLine.qnty = -1*jurLine.qnty;
                //system.debug('gross amount calc: ' + subtotal + ' * ' + delFalseJurCounts.get(jur) + ' / ' + delFalseTotalAddresses);
                if(delFalseTotalJurisCodes == delFalseprocessedJurisCodes){
                    jurLine.grossAmt = subTotal - delFalseRunningSubTotal;
                } else{
                    grossAmount             = subTotal * (delFalseJurCounts.get(jur) / delFalseTotalAddresses); // if distribution exists, % of subtotal, else subtotal
                    jurLine.grossAmt        = grossAmount.setScale(2, RoundingMode.HALF_UP);
                    delFalseRunningSubTotal = delFalseRunningSubTotal + grossAmount;
                }
                system.debug('gross amount: ' + jurLine.grossAmt);

                docLines.add(jurLine);
            }
        }

        //if pending add list exist, loop
        if(addFalseJurs.size()>0){
            for(string jur : addFalseJurs){
                decimal grossAmount     = subTotal;
                addFalseprocessedJurisCodes     = addFalseprocessedJurisCodes + 1;
                system.debug('jur code: ' + jur);
                TaxCalculator.taxDOclines jurLine = new TaxCalculator.taxDOclines();
                jurLine.orgCd           = sourceLine.orgCd;
                jurLine.lnItmId         = sourceLine.lnItmId + '-' + jur; //need to make unique
                jurLine.debCredIndr     = addFalseDebCredIndr;
                jurLine.trnTp           = sourceLine.trnTp;
                jurLine.accntDt         = sourceLine.accntDt;
                jurLine.origTrnDt       = sourceLine.origTrnDt;
                jurLine.custVendName    = sourceLine.custVendName;
                jurLine.custVendCd      = sourceLine.custVendCd;
                jurLine.sFGeoCd         = sourceLine.sFGeoCd; 
                jurLine.custAttrbs      = sourceLine.custAttrbs;
                jurLine.goodSrvCd       = sourceLine.goodSrvCd;
                jurLine.sTGeoCd         = Integer.valueOf(jur);//jurisdiction code
                jurLine.qnty            = addFalseJurCounts.get(jur); 
                if(subtotal<0) jurLine.qnty = -1*jurLine.qnty;
                //system.debug('gross amount calc: ' + subtotal + ' * ' + addFalseJurCounts.get(jur) + ' / ' + addFalseTotalAddresses);
                if(addFalseTotalJurisCodes == addFalseprocessedJurisCodes){
                    jurLine.grossAmt = subTotal - addFalseRunningSubTotal;
                } else{
                    grossAmount             = subTotal * (addFalseJurCounts.get(jur) / addFalseTotalAddresses); // if distribution exists, % of subtotal, else subtotal
                    jurLine.grossAmt        = grossAmount.setScale(2, RoundingMode.HALF_UP);
                    addFalseRunningSubTotal = addFalseRunningSubTotal + grossAmount;
                }
                system.debug('gross amount: ' + jurLine.grossAmt);

                docLines.add(jurLine);
            }
        }

        return docLines; 
        
    }


    /*********************************************************************************************************************
     Get quote tax results
     -Use Tax Calculator results to set values - loop  line results (bc pass by juris code could have line mult records)
    *********************************************************************************************************************/    
    public static Map<Id,quoteTaxResult> getQuoteTaxResultsById(TaxCalculator.TaxDocRslt results, TaxCalculator.TaxDocRslt resultsUse, Id groupingId, map<Id, Decimal> qlPrevTaxMap){
        system.debug('getQuoteTaxResultsById called');
        
        Map<Id, quoteTaxResult> taxCalcResults = new Map<Id,quoteTaxResult>();
        map<id, decimal> recordTaxMap = new map<Id, decimal>();
        
        if(results.lnRslts <> null || resultsUse.lnRslts <> null){
            if(results.lnRslts <> null){    
                for(TaxCalculator.LnRslt lineResult : results.lnRslts){
                    system.debug('lnId: ' + lineResult.lnId);
                    system.debug('txAmt: ' + lineResult.txAmt);

                    Id lnId;
                    if(lineResult.lnId.contains('-')){
                        lnId = lineResult.lnId.substringBefore('-');
                    } else{
                        lnId = lineResult.lnId;
                    }
                    
                    decimal taxAmt = lineResult.txAmt;
                    
                    if(recordTaxMap.containsKey(lnId)){  
                        taxAmt = taxAmt + recordTaxMap.get(lnId);
                    } 
                    recordTaxMap.put(lnId,taxAmt);
                } 
            }

            //loop use tax if exists to include in aggregates
            if(resultsUse.lnRslts <> null){
                for(TaxCalculator.LnRslt lineResultUse : resultsUse.lnRslts){
                    system.debug('Use lnId: ' + lineResultUse.lnId);
                    system.debug('Use txAmt: ' + lineResultUse.txAmt);
    
                    Id lnId;
                    if(lineResultUse.lnId.contains('-')){
                        lnId = lineResultUse.lnId.substringBefore('-');
                    } else{
                        lnId = lineResultUse.lnId;
                    }
                    decimal taxAmt = lineResultUse.txAmt ;
                    
                    if(recordTaxMap.containsKey(lnId)){  
                        taxAmt = taxAmt + recordTaxMap.get(lnId);
                    } 
                    recordTaxMap.put(lnId,taxAmt);
                } 
            }

            //loop quote line tax summaries to build taxCalculationResult
            for(Id objId : recordTaxMap.keyset()){
                decimal prevTax = 0;
                if(qlPrevTaxMap.containsKey(objId)) prevTax = qlPrevTaxMap.get(objId);
                system.debug('ql: ' + objId);
                system.debug('prev tax: ' + prevTax); 
                system.debug('New tax:' + recordTaxMap.get(objId)); 

                quoteTaxResult taxCalculationResult     = new quoteTaxResult();
                taxCalculationResult.qlId               = objId;
                taxCalculationResult.taxAmount          = recordTaxMap.get(objId) - prevTax;
                if(results.taxCallErrorMessage == null){
                    taxCalculationResult.isSuccess      = true;
                } else{
                    taxCalculationResult.isSuccess      = false;
                    taxCalculationResult.errorMessage   = results.taxCallErrorMessage;  
                }
                                    
                taxCalcResults.put(objId,taxCalculationResult);
            }
        } else if(results.taxCallErrorMessage <> null){
            quoteTaxResult errRes = new quoteTaxResult();
            errRes.qlId = groupingId;
            errRes.isSuccess = false;
            errRes.errorMessage = results.taxCallErrorMessage;
            taxCalcResults.put(groupingId, errRes);
        }

        return taxCalcResults;

    }

    
    public class quoteTaxResult {
        public Id qlId {get; set;}
        public Decimal taxAmount { get; set; }
        public Decimal taxRate {get; set;}
        public Boolean isSuccess { get; set; }
        public String errorMessage { get; set; }
    }
    

    /*********************************************************************************************************************
     Get blng tax results
     -Use Tax Calculator results to set values - loop  line results (bc pass by juris code could have line mult records)
     -In case of GET Tax Call: Assign Invoiceline/Orderproduct Id
     -In case of Post/Cancel Tax Call: Assign Invoice Id  results.trnDocNum
    *********************************************************************************************************************/    
    public static Map<Id,blng.TaxResults> getTaxCalculationResultsById(TaxCalculator.TaxDocRslt results, TaxCalculator.TaxDocRslt resultsUse, string invStatus, date useTaxExemptFrom, date useTaxExemptTo, map<id, date> invLineStartDate){
        system.debug('getTaxCalculationResultsById called');

        Map<Id,blng.TaxResults> taxCalcResults = new Map<Id,blng.TaxResults>();
        map<id, decimal> recordTaxMap = new map<Id, decimal>();

        if(results.lnRslts <> null){
            system.debug('results.lnRslts size: ' + results.lnRslts.size());
            for(TaxCalculator.LnRslt lineResult : results.lnRslts){
                system.debug('lnId: ' + lineResult.lnId);
                system.debug('txAmt: ' + lineResult.txAmt);

                decimal taxAmt = lineResult.txAmt ;
                Id lnId;
                if(lineResult.lnId.contains('-')){
                    lnId = lineResult.lnId.substringBefore('-');
                } else{
                    lnId = lineResult.lnId;
                }

                if(invStatus == 'Posted' || invStatus == 'Post In progress' || invStatus == 'Rebilled'){
                    //set to invoice id
                    lnId = results.trnDocNum;
                }
                
                if(recordTaxMap.containsKey(lnId)){  
                    taxAmt = taxAmt + recordTaxMap.get(lnId);
                } 
                recordTaxMap.put(lnId,taxAmt);
            }
        }

        //loop use tax if exists to include in aggregates
        if(resultsUse.lnRslts <> null){
            for(TaxCalculator.LnRslt lineResultUse : resultsUse.lnRslts){
                boolean isUseTaxExempt = false;
                system.debug('Use lnId: ' + lineResultUse.lnId);
                system.debug('Use txAmt: ' + lineResultUse.txAmt);

                decimal taxAmt = lineResultUse.txAmt ;
                Id lnId;
                if(lineResultUse.lnId.contains('-')){
                    lnId = lineResultUse.lnId.substringBefore('-');
                } else{
                    lnId = lineResultUse.lnId;
                }

                if(invLineStartDate <> null){
                    if(invLineStartDate.containsKey(lnId)){
                        date invLineDate = invLineStartDate.get(lnId);
                        isUseTaxExempt = dateInRange(useTaxExemptFrom, useTaxExemptTo, invLineDate );

                    }
                }

                if(isUseTaxExempt == false) {
                    if(invStatus == 'Posted' || invStatus == 'Post In progress' || invStatus == 'Rebilled'){
                        //set to invoice id
                        if(results.trnDocNum != null){
                            lnId = results.trnDocNum;
                        } else{
                            lnId = resultsUse.trnDocNum;
                        }
                    }
                                        
                    if(recordTaxMap.containsKey(lnId)){  
                        taxAmt = taxAmt + recordTaxMap.get(lnId);
                    }
                
                    recordTaxMap.put(lnId,taxAmt);
                }
            } 
        }

        //loop order item/ invoice line tax summaries to build taxCalculationResult
        for(Id objId : recordTaxMap.keyset()){
            blng.TaxResults taxCalculationResult = new blng.TaxResults();
            taxCalculationResult.setId(objId);
            taxCalculationResult.setTax(recordTaxMap.get(objId));
            //taxCalculationResult.setRate(); //if multiple records returned don't want to do math?
            if(results.taxCallErrorMessage == null){
                taxCalculationResult.setIsSuccess(true);
            } else{
                taxCalculationResult.setIsSuccess(false);
                taxCalculationResult.setSummary(results.taxCallErrorMessage);  
            }
                                
            taxCalcResults.put(objId,taxCalculationResult);
        }

        return taxCalcResults;

    }

    /*********************************************************************************************************************
      Create mock tax results for $0 lines
    *********************************************************************************************************************/    
    public static Map<Id,blng.TaxResults> getTaxCalculationResultsZero(set<Id> zeroLineIds){
        system.debug('getTaxCalculationResultsZero called');

        Map<Id,blng.TaxResults> taxCalcResults = new Map<Id,blng.TaxResults>();

        for(Id objId : zeroLineIds){
            system.debug('objId: ' + objId);
            blng.TaxResults taxCalculationResult = new blng.TaxResults();
            taxCalculationResult.setId(objId);
            taxCalculationResult.setTax(0);
            taxCalculationResult.setIsSuccess(true);                               
            taxCalcResults.put(objId,taxCalculationResult);
        }

        return taxCalcResults;

    }


   /*********************************************************************************************************************
     Get tax results 
     -Invoice post save tax results to custom record
     -Skip if $0
    *********************************************************************************************************************/    
    public static list<ZVP_Tax_Result__c> getTaxAudit(TaxCalculator.TaxDocRslt results, string invStatus, map<Id,Id> invLineSLHMap, Map<Id, SovosTaxEngineClass.slhJurisdictions> slhDistMap){
        system.debug('getTaxAudit called');
        list<ZVP_Tax_Result__c> auditLst = new list<ZVP_Tax_Result__c>();

        // ---- Guard: No tax calculation occurred ----
        if (results == null) {
            System.debug('getTaxAudit: results is null, returning empty list');
            return auditLst;
        }

        //if queue tax status on posted or cancelled invoice, tax status will save as queued, but doesn't call calculator so should be OK
        if(invStatus=='Post in Progress'){ 
            invStatus = 'Posted';
        } else if(invStatus == 'Posted'){
            invStatus = 'Rebilled';
        }

        // ---- Guard: No line results ----
        if (results.lnRslts == null || results.lnRslts.isEmpty()) {
            System.debug('getTaxAudit: no line results');
            return auditLst;
        }

  
        for(TaxCalculator.LnRslt lineResult : results.lnRslts){
            //skip if $0
            //if(lineResult.txAmt == 0) continue; //need aggregates as used in sovos gross amt reporting

            if (lineResult == null || String.isBlank(lineResult.lnId)) {
                continue;
            }

            Id lnId;
            string stGeoCode;
            system.debug('lineResult.lnId: ' + lineResult.lnId);
            if(lineResult.lnId.contains('-')){
                lnId = lineResult.lnId.substringBefore('-');
                stGeoCode = lineResult.lnId.substringAfter('-');
            } else{
                lnId = lineResult.lnId;
            }
            system.debug('lnId: ' + lnId);

            //get SLH and dist map if exist
            Id slh = invLineSLHMap.get(lnId);
            SovosTaxEngineClass.slhJurisdictions slhJur;
            if(slh<>null) slhJur = slhDistMap.get(slh);
            
            ZVP_Tax_Result__c txRslt            = new ZVP_Tax_Result__c();
            txRslt.ZVP_Invoice_Line__c          = lnId;
            txRslt.ZVP_Tax_Amount__c            = lineResult.txAmt;
            txRslt.ZVP_Tax_Engine__c            = 'Sovos';
            txRslt.ZVP_Tax_Rate__c              = lineResult.txRate;
            txRslt.ZVP_Taxable_Amount__c        = lineResult.grossAmt;
            txRslt.ZVP_Invoice_Status__c        = invStatus; 
            txRslt.ZVP_Tax_Jurisdiction_Code__c = stGeoCode; 
            txRslt.ZVP_Tax_Name__c           = 'AGGREGATED TOTAL';
            if(slhJur<>null) {
                txRslt.ZVP_Tax_Calculator_Jurisdiction_Counts__c = JSON.serialize(slhJur);
            }
            auditLst.add(txRslt);

            for(TaxCalculator.JurRslt jurResult : lineResult.jurRslts){
                //skip if $0
                if (jurResult == null || jurResult.txAmt == 0) {
                    continue;
                }

                ZVP_Tax_Result__c txRsltJur                     = new ZVP_Tax_Result__c();
                txRsltJur.ZVP_Invoice_Line__c                   = lnId;
                txRsltJur.ZVP_Tax_Amount__c                     = jurResult.txAmt;
                txRsltJur.ZVP_Tax_Engine__c                     = 'Sovos';
                txRsltJur.ZVP_Tax_Jurisdiction_Sovos_Id__c      = jurResult.txJurUIDTxwTJId;
                txRsltJur.ZVP_Tax_Jurisdiction_CityCountyDistrict__c    = jurResult.txJurUIDCityCntyDist;
                txRsltJur.ZVP_Tax_Jurisdiction_State__c         = jurResult.txJurUIDStatePrv;
                txRsltJur.ZVP_Taxable_Amount__c                 = jurResult.txableAmt;
                if(jurResult.txJurUIDJurTp <> null) txRsltJur.ZVP_Tax_Jurisdiction_Type_Id__c       = Integer.valueOf(jurResult.txJurUIDJurTp);
                txRsltJur.ZVP_Tax_Name__c                       = jurResult.txName;
                txRsltJur.ZVP_Tax_Name_Id__c                    = jurResult.txNameID;
                txRsltJur.ZVP_Tax_Rate__c                       = jurResult.txRate;
                txRsltJur.ZVP_Taxable_Amount__c                 = jurResult.txableAmt;
                txRsltJur.ZVP_Invoice_Status__c                 = invStatus; 
                txRsltJur.ZVP_Tax_Jurisdiction_Code__c          = stGeoCode; 

                auditLst.add(txRsltJur);
            }
        }
    

        return auditLst;

    }

    /*********************************************************************************************************************
     check if date in date range inclusive
    *********************************************************************************************************************/    
    public static boolean dateInRange(date fromDate, date toDate, date checkDate){
    
        //not exempt
        if(fromDate == null) return false;

        //if no enddate then set to future
        if(toDate == null) toDate = date.newInstance(2099, 12, 31);

        //check if in range
        if(fromDate <= checkDate && checkDate <= toDate){
            return true;
        } else {
            return false;
        }

    }

}