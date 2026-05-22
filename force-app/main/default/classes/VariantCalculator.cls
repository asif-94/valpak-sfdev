public with sharing class VariantCalculator {

    public class invalidVariantException extends Exception {}

    //can pass quote line or order product
    public static string getVariant(string sourceObject, Id recordId, sObject recordData){
        string variantName;

        //return null if missing parameters
        if(sourceObject==null) return variantName;
        if(recordId==null && recordData==null) return variantName;
        
        //Get variant list
        list<ZVP_Variant__c> variantList = Util.getVariants();
            
        //get record and set variables
        string promo;
        string franchiseStatus;
        decimal qty;
        date startDate;
        date endDate;
        boolean imprinting;
        id productId;

        if(sourceObject == 'Quote Line'){
            SBQQ__QuoteLine__c ql;
            if(recordData != null){
                ql = (SBQQ__QuoteLine__c)recordData;
            } else {
                ql = [
                    SELECT Id
                    ,SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name
                    ,SBQQ__Quote__r.SBQQ__StartDate__c
                    ,SBQQ__Quantity__c
                    ,ZVP_Imprinting__c
                    ,SBQQ__Product__c
                    ,SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c
                    ,ZVP_Discount_Promotion__c
                    FROM SBQQ__QuoteLine__c
                    WHERE Id = :recordId
                ][0];
            }

            startDate = ql.SBQQ__Quote__r.SBQQ__StartDate__c;
            qty = ql.SBQQ__Quantity__c;
            imprinting = ql.ZVP_Imprinting__c;
            productId = ql.SBQQ__Product__c;
            franchiseStatus = ql.SBQQ__Quote__r.SBQQ__Account__r.ZVP_Franchise__r.ZVP_Franchise_s_Status__c;
            if(ql.SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program'){
                promo = ql.SBQQ__Quote__r.ZVP_Sales_Campaign__r.Name;
            }else{
                promo = ql.ZVP_Discount_Promotion__c;
            }

        } else if(sourceObject == 'Order Product'){
            orderItem op;
            if(recordData != null){
                op = (orderItem)recordData;
            } else {
                op = [
                SELECT Id
                ,Order.ZVP_Sales_Campaign__r.Name
                ,Order.ZVP_Contract__r.StartDate
                ,Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c
                ,Quantity
                ,ZVP_Imprinting__c
                ,Product2Id
                ,ZVP_Discount_Promotion__c
                ,ZVP_Sales_Line_Header__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__Quantity__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Imprinting__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__Product__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Discount_Promotion__c
                ,SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c  
                FROM OrderItem
                WHERE Id = :recordId
                ][0];
            }
            startDate = op.Order.ZVP_Contract__r.StartDate;
            franchiseStatus = op.Order.Account.ZVP_Franchise__r.ZVP_Franchise_s_Status__c;

            //interface typically passes child lines ex. CP44_Local
            if(op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Sales_Line_Header__c <> null){
                qty = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__Quantity__c;
                imprinting = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Imprinting__c;
                productId = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.SBQQ__Product__c;
                if(op.Order.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program'){
                    promo = op.Order.ZVP_Sales_Campaign__r.Name;
                }else{
                    promo = op.SBQQ__QuoteLine__r.SBQQ__RequiredBy__r.ZVP_Discount_Promotion__c;
                }
            } else {
                qty = op.Quantity;
                imprinting = op.ZVP_Imprinting__c;
                productId = op.Product2Id;
                if(op.Order.ZVP_Sales_Campaign__r.Name == 'Neighborly Preferred Vendor Program'){
                    promo = op.Order.ZVP_Sales_Campaign__r.Name;
                }else{
                    promo = op.ZVP_Discount_Promotion__c;
                }
            }

        }


        if(variantList.size()>0){

            list<ZVP_Variant__c> checkVariants = new list<ZVP_Variant__c>();
            map<Id, string> prodVarDefaultMap = new map<Id,String>();

            for(ZVP_Variant__c v : variantList){
                //default map
                if(v.ZVP_Default__c){
                    prodVarDefaultMap.put(v.ZVP_Product__c, v.ZVP_Variant__c);
                }

                //narrow down to match on promotion, quantity, and date
                if(v.ZVP_Promotion__c == promo && 
                    v.ZVP_Start_Date__c <= startDate && 
                    startDate <= v.ZVP_End_Date__c &&
                    v.ZVP_From_Quantity__c <= qty &&
                    qty <= v.ZVP_To_Quantity__c &&
                    v.ZVP_Unique_Imprinting__c == imprinting){
                        checkVariants.add(v);
                    }
            }

            if(checkVariants.size()>0){
                
                for(ZVP_Variant__c cv : checkVariants){
                    system.debug('check variant ' + cv.Id);
                    //future check for franchise and if not null then check for match and skip franchise status check?

                    //check franchise status + product combo
                    if(cv.ZVP_Franchise_Status__c <> NULL && cv.ZVP_Product__c <> NULL){
                        system.debug('variant franchise status and product specific');
                        if(franchiseStatus == cv.ZVP_Franchise_Status__c && productId == cv.ZVP_Product__c){
                            variantName = cv.ZVP_Variant__c;
                        }
                    //check franchise status
                    } else if (cv.ZVP_Franchise_Status__c <> NULL){
                        system.debug('variant franchise status specific');
                        if(franchiseStatus == cv.ZVP_Franchise_Status__c){
                            variantName = cv.ZVP_Variant__c;
                        }
                    //check product    
                    } else if(cv.ZVP_Product__c <> NULL){
                        system.debug('variant product specific');
                        if(productId == cv.ZVP_Product__c){
                            variantName = cv.ZVP_Variant__c;
                        }
                    //else only 1 match    
                    } else{
                        system.debug('variant generic');
                        variantName = cv.ZVP_Variant__c;
                    }


                }
            } 

            //invalid combo and set default for product
            if(variantName==NULL){
                system.debug('No match. Use product default');
                variantName = prodVarDefaultMap.get(productId);
            }
            
            //no match - missing master data
       /*     if(variantName==NULL && !Test.isRunningTest()){
                throw new InvalidHeaderException('No variant found for ' + recordId);
            }*/
        }

        return variantName;
    }

}