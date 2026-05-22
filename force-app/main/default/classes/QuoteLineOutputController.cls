/**
 * Created by akantipu on 11/13/2019.
 */

global class QuoteLineOutputController {

    global Id     varquoteId    {get; set;}
    
    global string getApprovalURL(){
        system.debug('Label URL:' + Label.Approval_Icon_URL);  
        return Label.Approval_Icon_URL ;
    }
    global List<SBQQ__QuoteLine__c> getQuoteLines() {
        return [
                SELECT id, name, SBQQ__Number__c, ZVP_Approval_Needed_Icon__c, SBQQ__EffectiveStartDate__c,
                        ZVP_Product_Output__c, ZVP_Discount_Promotion__c, ZVP_Quantity_Output__c,
                        ZVP_Rate_Card_Price__c,SBQQ__ListPrice__c, SBQQ__AdditionalDiscount__c,
                        SBQQ__AdditionalDiscountAmount__c,   SBQQ__NetPrice__c,  SBQQ__NetTotal__c, ZVP_Monthly_Investment_Output__c,
                        ZVP_Sales_Campaign_Name__c, ZVP_Late_Request_Text__c,ZVP_Approval_Required__c,
                        ZVP_Previous_Sale_List_Price__c , ZVP_List_Price_Change_Per__c,
                        ZVP_Multclient__c , ZVP_Sales_Promo__c 
                FROM SBQQ__QuoteLine__c
                WHERE SBQQ__Quote__c = :this.varquoteId
                ORDER BY SBQQ__Number__c
        ];
        
    }

}