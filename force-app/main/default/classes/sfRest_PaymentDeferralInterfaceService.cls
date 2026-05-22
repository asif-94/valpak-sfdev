@RestResource(urlMapping='/PaymentDeferralInterfaceService/*')
    global with sharing class sfRest_PaymentDeferralInterfaceService {
        global class MyException extends Exception {}
        @HttpPost
        global static List<PaymentDeferral> GetPaymentDeferral(String FinancialPeriodId){
            List<PaymentDeferral> retData = new List<PaymentDeferral>();

            system.debug('FinancialPeriodId:' + FinancialPeriodId );

            List<blng__FinancePeriod__c> fps = [
            select Id, Name,blng__PeriodStatus__c,  blng__PeriodStartDate__c, 
                blng__PeriodEndDate__c, blng__LegalEntity__r.ZVP_Franchise__r.AccountNumber,  
                ZVP_Sent_Timestamp__c
                from blng__FinancePeriod__c 
                where Id = :FinancialPeriodId ];
            if ( fps.size() == 0){
                throw new MyException('Finance Period record Not Found:' + FinancialPeriodId);
            }
            blng__FinancePeriod__c  fp = fps[0];  
            Datetime st_dttime  = Util.DatetoDateTime(fp.blng__PeriodStartDate__c);
            Datetime end_dttime  = Util.DatetoDateTime(fp.blng__PeriodEndDate__c.addDays(1)); // Next Day 0th Hour
            system.debug('st_dttime:' + st_dttime );
            system.debug('end_dttime:' + end_dttime );
            system.debug('Franchise:' + fp.blng__LegalEntity__r.ZVP_Franchise__r.AccountNumber );
//-------------------------------------------------------------------------------------------------------//
//Pass Payment (un)allocations
//If the payment created date is in the current fiscal month and the allocated invoice line (mailing) date is future fiscal month 
//If payment created date in past fiscal month and allocation date is current fiscal month and allocated invoice line date is future fiscal month
//Note above covers desired behavior to SKIP if payment created date in past fiscal month and allocation date is current fiscal month and allocated invoice line date is current fiscal month

            for ( blng__PaymentAllocationInvoiceLine__c pa: [select Id ,Name,ZVP_Allocation_Date__c,    blng__Amount__c, CreatedDate ,blng__Type__c,
                blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
                blng__InvoiceLine__r.blng__Invoice__r.Name,blng__InvoiceLine__r.ZVP_Product_Code__c, 
                blng__Payment__c,blng__Payment__r.CreatedDate,
                blng__Payment__r.blng__PaymentDate__c,  blng__Payment__r.Name, blng__Payment__r.blng__Amount__c,
                blng__Payment__r.blng__RefundsAllocations__c, blng__Payment__r.blng__RefundsUnallocations__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name
            from blng__PaymentAllocationInvoiceLine__c
            where ( (blng__Payment__r.blng__PaymentDate__c	 >= :fp.blng__PeriodStartDate__c 
                and blng__Payment__r.blng__PaymentDate__c < :fp.blng__PeriodEndDate__c ) or 
                    ( blng__Payment__r.blng__PaymentDate__c	 < :fp.blng__PeriodStartDate__c 
                        and ZVP_Allocation_Date__c	 >= :st_dttime 
                        and ZVP_Allocation_Date__c < :end_dttime) )
                and blng__InvoiceLine__r.blng__StartDate__c > :fp.blng__PeriodEndDate__c 
            and blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__c = :fp.blng__LegalEntity__c
            order by blng__Payment__r.Name , Name
            ]){
                PaymentDeferral pdef = prepare_payinvline(pa, fp);
                retData.add(pdef);
            }
//Pass Credit Note (un)allocations 
//If the CN creation date is in the current fiscal month and the allocated invoice line (mailing) date is future fiscal month 
//If CN created date in past fiscal month and allocation date is current fiscal month and the allocated invoice line (mailing) date is future fiscal month 

            for ( blng__CreditNoteAllocation__c cna: [select Id ,Name,    blng__Amount__c, CreatedDate , blng__Type__c,ZVP_Allocation_Date__c,
                blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
                blng__InvoiceLine__r.blng__Invoice__r.Name,
                blng__CreditNoteLine__r.Name, 
                blng__CreditNoteLine__r.CreatedDate,  
                blng__CreditNoteLine__r.blng__CreditNote__r.Name, 
                blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c,
                blng__CreditNoteLine__r.blng__TotalAmount__c,
                blng__CreditNoteLine__r.blng__CreditNoteLineDate__c,
                blng__InvoiceLine__r.ZVP_Product_Code__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name,
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c,
                blng__InvoiceLine__r.blng__OrderProduct__r.SBQQ__QuoteLine__r.ZVP_Distribution_Type__c
                from blng__CreditNoteAllocation__c
                where ( (blng__CreditNoteLine__r.blng__CreditNoteLineDate__c	 >= :fp.blng__PeriodStartDate__c 
                        and blng__CreditNoteLine__r.blng__CreditNoteLineDate__c < :fp.blng__PeriodEndDate__c ) or 
                        ( blng__CreditNoteLine__r.blng__CreditNoteLineDate__c	 < :fp.blng__PeriodStartDate__c 
                            and ZVP_Allocation_Date__c	 >= :st_dttime 
                            and ZVP_Allocation_Date__c < :end_dttime) )
                    and blng__InvoiceLine__r.blng__StartDate__c > :fp.blng__PeriodEndDate__c 
                    and blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__c = :fp.blng__LegalEntity__c
                    order by blng__CreditNoteLine__r.blng__CreditNote__r.Name, Name
                    ]){
                        PaymentDeferral pdef = prepare_cnainvline(cna, fp);
                        retData.add(pdef);
                }       // CN Alloc

//Pass Payment to DN Line (un)allocations 
//If the payment created date is in the current fiscal month and the allocated DN’s invoice line date is future fiscal month (don’t care about dn date, just the inv line it sits on) 
//If payment created date in past fiscal month and allocation date is current fiscal month and the allocated DN’s invoice line date is future fiscal month (don’t care about dn date, just the inv line it sits on)
                for ( blng__PaymentAllocationDebitNoteLine__c pdna: [select Id ,Name,    blng__Amount__c, CreatedDate , blng__Type__c,
                blng__InvoiceLine__r.CreatedDate,blng__InvoiceLine__r.blng__StartDate__c, blng__InvoiceLine__c, blng__InvoiceLine__r.name, blng__InvoiceLine__r.blng__Subtotal__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__DueDate__c, blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c,
                blng__InvoiceLine__r.blng__Invoice__r.Name,
                ZVP_Allocation_Date__c,blng__Payment__r.CreatedDate,
                blng__DebitNoteLine__r.Name,blng__DebitNoteLine__r.blng__DebitNoteLineDate__c, 
                blng__DebitNoteLine__r.CreatedDate,   
                blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c,
                blng__DebitNoteLine__r.blng__TotalAmount__c,
                blng__DebitNoteLine__r.blng__DebitNote__r.Name,
                blng__InvoiceLine__r.ZVP_Product_Code__c,
                blng__Payment__r.blng__PaymentDate__c,  blng__Payment__r.Name, blng__Payment__r.blng__Amount__c,
                blng__Payment__r.blng__RefundsAllocations__c, blng__Payment__r.blng__RefundsUnallocations__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.Name,
                blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__r.name
                from blng__PaymentAllocationDebitNoteLine__c
                    where ( (blng__Payment__r.blng__PaymentDate__c	 >= :fp.blng__PeriodStartDate__c 
                            and blng__Payment__r.blng__PaymentDate__c < :fp.blng__PeriodEndDate__c ) or 
                            ( blng__Payment__r.blng__PaymentDate__c	 < :fp.blng__PeriodStartDate__c 
                                and ZVP_Allocation_Date__c	 >= :st_dttime 
                                and ZVP_Allocation_Date__c < :end_dttime) )
                        and blng__InvoiceLine__r.blng__StartDate__c > :fp.blng__PeriodEndDate__c 
                        and blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.ZVP_Legal_Entity__c = :fp.blng__LegalEntity__c
                        order by blng__InvoiceLine__r.blng__Invoice__r.Name, Name
                        ]){
                        PaymentDeferral pdef = prepare_ppdnainvline(pdna, fp);
                        retData.add(pdef);
                }       // DN Alloc

            return retData;
        }
//-------------------------------------------------------------------------------------------------------//
        // Payment Alloc
        global static PaymentDeferral prepare_payinvline(blng__PaymentAllocationInvoiceLine__c r, blng__FinancePeriod__c fp){
            PaymentDeferral pdef = new PaymentDeferral();
            pdef.AllocationId = r.id;
            pdef.Franchise = r.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
            pdef.ClientId = r.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c;
            pdef.AllocationNumber = r.Name;
            pdef.AllocationCreateDate = r.CreatedDate;
            pdef.AllocationAmount = r.blng__Amount__c;
            pdef.AllocationType = r.blng__Type__c;
            pdef.SourceTotal = r.blng__Payment__r.blng__Amount__c;
            pdef.AllocationDate = r.ZVP_Allocation_Date__c;
            pdef.PaymentCreateDate = r.blng__Payment__r.CreatedDate;
            pdef.SourceName = r.blng__Payment__r.Name;  
            pdef.AdjustmentType = '';     
            pdef.ObjectDate = r.blng__Payment__r.blng__PaymentDate__c;
            pdef.InvoiceNumber = r.blng__InvoiceLine__r.blng__Invoice__r.Name;
            pdef.InvoiceLineCreatedDate = r.blng__InvoiceLine__r.CreatedDate;
            pdef.InvoiceLineStartDate = r.blng__InvoiceLine__r.blng__StartDate__c;
            pdef.InvoiceTotalAmount = r.blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c;
            pdef.ProductCode = r.blng__InvoiceLine__r.ZVP_Product_Code__c;
            pdef.InterfaceFiscPeriod = fp.blng__PeriodEndDate__c.Year() + ('000' + fp.blng__PeriodEndDate__c.Month()).right(3);
            pdef.comments = '';
            return pdef;
        }
        // Credit Note Alloc
        global static PaymentDeferral prepare_cnainvline(blng__CreditNoteAllocation__c cna, blng__FinancePeriod__c fp){
            PaymentDeferral pdef = new PaymentDeferral();
            pdef.AllocationId = cna.id;
            pdef.Franchise = cna.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
            pdef.ClientId = cna.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c;
            pdef.AllocationNumber = cna.Name;
            pdef.AllocationCreateDate = cna.CreatedDate;
            pdef.AllocationAmount = cna.blng__Amount__c;
            pdef.AllocationType = cna.blng__Type__c;
            pdef.SourceTotal = cna.blng__CreditNoteLine__r.blng__TotalAmount__c;
            pdef.AllocationDate = cna.ZVP_Allocation_Date__c;
            pdef.PaymentCreateDate = cna.blng__CreditNoteLine__r.CreatedDate;
            pdef.SourceName = cna.blng__CreditNoteLine__r.blng__CreditNote__r.Name;  
            pdef.AdjustmentType = cna.blng__CreditNoteLine__r.blng__CreditNote__r.ZVP_Credit_Adjustment_Type__c;     
            pdef.ObjectDate = cna.blng__CreditNoteLine__r.blng__CreditNoteLineDate__c;
            pdef.InvoiceNumber = cna.blng__InvoiceLine__r.blng__Invoice__r.Name;
            pdef.InvoiceLineCreatedDate = cna.blng__InvoiceLine__r.CreatedDate;
            pdef.InvoiceLineStartDate = cna.blng__InvoiceLine__r.blng__StartDate__c;
            pdef.InvoiceTotalAmount = cna.blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c;
            pdef.ProductCode = cna.blng__InvoiceLine__r.ZVP_Product_Code__c;
            pdef.InterfaceFiscPeriod = fp.blng__PeriodEndDate__c.Year() + ('000' + fp.blng__PeriodEndDate__c.Month()).right(3);
            pdef.comments = '';
            return pdef;
        }
        // Debit Note Alloc
        global static PaymentDeferral prepare_ppdnainvline(blng__PaymentAllocationDebitNoteLine__c pdna, blng__FinancePeriod__c fp){
            PaymentDeferral pdef = new PaymentDeferral();
            pdef.AllocationId = pdna.id;
            pdef.Franchise = pdna.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_Franchise__r.AccountNumber;
            pdef.ClientId = pdna.blng__InvoiceLine__r.blng__Invoice__r.blng__Account__r.ZVP_External_ID__c;
            pdef.AllocationNumber = pdna.Name;
            pdef.AllocationCreateDate = pdna.CreatedDate;
            pdef.AllocationAmount = pdna.blng__Amount__c;
            pdef.AllocationType = pdna.blng__Type__c;
            pdef.SourceTotal = pdna.blng__Payment__r.blng__Amount__c;
            pdef.AllocationDate = pdna.ZVP_Allocation_Date__c;
            pdef.PaymentCreateDate = pdna.blng__Payment__r.CreatedDate;
            pdef.SourceName = pdna.blng__Payment__r.Name;  
            pdef.AdjustmentType = pdna.blng__DebitNoteLine__r.blng__DebitNote__r.ZVP_Debit_Adjustment_Type__c;     
            pdef.ObjectDate = pdna.blng__Payment__r.blng__PaymentDate__c;
            pdef.InvoiceNumber = pdna.blng__InvoiceLine__r.blng__Invoice__r.Name;
            pdef.InvoiceLineCreatedDate = pdna.blng__InvoiceLine__r.CreatedDate;
            pdef.InvoiceLineStartDate = pdna.blng__InvoiceLine__r.blng__StartDate__c;
            pdef.InvoiceTotalAmount = pdna.blng__InvoiceLine__r.blng__Invoice__r.blng__TotalAmount__c;
            pdef.ProductCode = pdna.blng__InvoiceLine__r.ZVP_Product_Code__c;
            pdef.InterfaceFiscPeriod = fp.blng__PeriodEndDate__c.Year() + ('000' + fp.blng__PeriodEndDate__c.Month()).right(3);
            pdef.comments = '';
            return pdef;
        }
//-------------------------------------------------------------------------------------------------------//        
        global class PaymentDeferral {
            global String Franchise {get;set;}
            global String ClientId {get;set;}
            global String AllocationNumber {get;set;}
            global Id AllocationId {get;set;}
            global Decimal SourceTotal {get;set;}
            global Datetime AllocationCreateDate {get;set;}
            global Decimal AllocationAmount {get;set;}
            global Datetime AllocationDate {get;set;}
            global Datetime PaymentCreateDate {get;set;}
            global String AllocationType {get;set;}       // Allocation/Unallocation
            global String SourceName {get;set;}           //PDC_NUMBER  
            global String AdjustmentType {get;set;}     
            global Date  ObjectDate {get;set;}    //Payment Date, CN Date, DN Date - PDC_POSTEDDATE
            global String   InvoiceNumber {get;set;}
            global Datetime InvoiceLineCreatedDate {get;set;}
            global Datetime InvoiceLineStartDate {get;set;}
            global Decimal InvoiceTotalAmount {get;set;}
            global String   ProductCode {get;set;}
            global String   InterfaceFiscPeriod {get;set;}
            global String  comments {get;set;}    // Additional Field
        }        
    }