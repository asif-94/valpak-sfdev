/**
 * Created by akantipu on 2/25/2020.
 */

public with sharing class ZVP_QuoteCommissionController {
    Id qtId ;
    public Decimal totalComp{ get; set; }
    public  ZVP_QuoteCommissionController (){
        qtid = ApexPages.currentPage().getParameters().get('Id');

    }

    public SBQQ__Quote__c getQt() {
        SBQQ__Quote__c qt = [select id, Name, SBQQ__Status__c from SBQQ__Quote__c
                            where id = :qtid limit 1];
        return qt;
    }

    public List<SBQQ__QuoteLine__c> getQtLines() {
        return [select id, Name from SBQQ__QuoteLine__c
                where SBQQ__Quote__c = :qtid];
    }

    public List<ZVP_Compensation_Calculations__c> getCommCalcs() {
        totalComp = 0;
        List<ZVP_Compensation_Calculations__c> lstcc = [select id, Name,ZVP_User_Staff_Name__c,
                ZVP_Percentage_Responsible__c,
                        ZVP_Account__c, ZVP_Compensation_Date__c,
                ZVP_Calculation_Type__c, ZVP_Compensation_Type__c,
                ZVP_Calculated_Net_Total__c,ZVP_Calculated_Compensation_Amount__c, ZVP_Calculated_Comm_Rate__c,
                ZVP_Submitted_Date__c, ZVP_Quote_Line__c,
                ZVP_Quote_Line__r.SBQQ__Number__c, ZVP_Quote_Line__r.SBQQ__ProductCode__c
        from ZVP_Compensation_Calculations__c
        where ZVP_Quote_Line__r.SBQQ__Quote__c = :qtid
        order by ZVP_Quote_Line__r.SBQQ__Number__c];
        for (ZVP_Compensation_Calculations__c cc: lstcc ) {
            //cc.ZVP_Percentage_Responsible__c = cc.ZVP_Percentage_Responsible__c.setscale(1);
            totalComp += cc.ZVP_Calculated_Compensation_Amount__c;
        }


        totalComp = totalComp.setScale(2);
        return lstcc;
    }

}