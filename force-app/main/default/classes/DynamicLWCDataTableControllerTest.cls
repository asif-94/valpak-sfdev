@IsTest
public with sharing class DynamicLWCDataTableControllerTest {
    @TestSetup
    static void setup() {
        
        CPQ_TestUtils.TestData testData = new  CPQ_TestUtils.TestData();

        ZVP_Zip_Code__c zip = new ZVP_Zip_Code__c();
        zip.Name = '11111';
        zip.ZVP_CBSA__c = 'Springfield, MA';
        zip.ZVP_City__c = 'CHESTER';
        zip.ZVP_County_Name__c = 'WORCESTER';
        zip.ZVP_State__c = 'FL';
        zip.ZVP_DMA_Name__c = 'Springfield-Holyoke, MA';
        zip.ZVP_Franchise__c = testData.franchiseAccount.Id;
        insert zip;

        system.debug('zip Id: ' + zip.Id);
/*
        ZVP_Dynamic_Table_DataTable__mdt rec  = new ZVP_Dynamic_Table_DataTable__mdt();
        rec.ZVP_Field_Value__c = 'Name:text, ZVP_City__c:text, ZVP_County_Name__c:text, ZVP_State__c:text, ZVP_CBSA__c:text, ZVP_DMA_Name__c:text, ZVP_Primary_NTA__c:text, ZVP_Franchise_Name__c:text';
        rec.ZVP_Header_Value__c = 'Zip, City, County, State, CBSA, DMA, Primary NTA, Franchise';
        rec.ZVP_Query_FROM__c = 'ZVP_Zip_Code__c';
        rec.ZVP_Query_LIMIT__c = '10';
        rec.ZVP_Query_ORDER_BY__c = 'Name';
        rec.ZVP_Query_SELECT__c = 'Name, ZVP_City__c, ZVP_County_Name__c, ZVP_State__c, ZVP_CBSA__c, ZVP_DMA_Name__c, ZVP_Primary_NTA__c, ZVP_Franchise_Name__c';
        rec.ZVP_Query_WHERE__c = 'ZVP_County_Name__c = \'WORCESTER\'';
        rec.ZVP_Table_Title__c = 'Base Zip';
        rec.DeveloperName = 'Base_Zip';
        insert rec;
*/
    }


    @IsTest
    static void testTableBuild() {
        DynamicLWCDataTableController.DataTableResponse tbl = new DynamicLWCDataTableController.DataTableResponse();
        tbl = DynamicLWCDataTableController.GetWrapperOfSObjectFieldColumnActionValues('Life_Event_Zips_Birthday_Female', null, True);
    }
}