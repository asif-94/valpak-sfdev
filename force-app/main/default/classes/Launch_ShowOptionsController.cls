/**
 * Created by pmelech on 9/26/2019.
 */

public with sharing class Launch_ShowOptionsController {


    @AuraEnabled
    public static String GetLaunchURL(){
        return (String) Valpak__c.getOrgDefaults().get(Valpak__c.Launch_API_URL__c);
    }

    @AuraEnabled
    public static List<ZVP_Launch_Campaign__c> GetExistingLaunchCampaignsByRecordId(Id recordId, String recordTypeName){
        switch on recordTypeName {
            when 'Account'{
                return [SELECT Id, Name, CreatedDate, LastModifiedDate, ZVP_LaunchId__c, ZVP_Account__c, ZVP_Process_Status__c, ZVP_Campaign_Name__c
                        FROM ZVP_Launch_Campaign__c
                        WHERE ZVP_Account__c = :recordId
                        AND ZVP_Process_Status__c = 'Pending'
                        ORDER BY LastModifiedDate DESC];
            }
            when 'Lead' {
                return [SELECT Id, Name, CreatedDate, LastModifiedDate, ZVP_LaunchId__c, ZVP_Account__c, ZVP_Process_Status__c, ZVP_Campaign_Name__c
                        FROM ZVP_Launch_Campaign__c
                        WHERE ZVP_Lead__c = :recordId
                        AND ZVP_Process_Status__c = 'Pending'
                        ORDER BY LastModifiedDate DESC];
            }
            when else{
                return new List<ZVP_Launch_Campaign__c>();
            }
        }
    }

    @AuraEnabled
    public static string CreateNewLaunchCampaign(Id recordId, String recordTypeName){
        switch on recordTypeName {
            when 'Account'{
                HttpResponse launchResp = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/api/ads/launch?accountId=' + recordId, 'POST', null, null);
                NewLaunchCampaignContract contract = (NewLaunchCampaignContract)JSON.deserialize(launchResp.getBody(), NewLaunchCampaignContract.class);

                Account client = [  SELECT Id, OwnerId, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber
                                    FROM Account
                                    WHERE Id = :recordId];

                Task newTask = CreateLaunchTask(client);

                ZVP_Launch_Campaign__c lord = new ZVP_Launch_Campaign__c();
                lord.ZVP_LaunchId__c = contract.id;
                lord.ZVP_Franchise__c = client.ZVP_Franchise__c;
                lord.ZVP_Franchise_Number__c = client.ZVP_Franchise__r.AccountNumber;
                lord.ZVP_Account__c = recordId;
                lord.OwnerId = client.OwnerId;
                lord.ZVP_TaskId__c = newTask.Id;

                upsert lord;

                return contract.id;
            }
            when 'Lead' {
                HttpResponse launchResp = Valpak_API_Service_Call_Wrapper.CallValpakAPIWithValidations('/api/ads/launch?leadId=' + recordId, 'POST', null, null);
                NewLaunchCampaignContract contract = (NewLaunchCampaignContract)JSON.deserialize(launchResp.getBody(), NewLaunchCampaignContract.class);

                Lead client = [ SELECT Id, OwnerId, ZVP_Franchise__c, ZVP_Franchise__r.AccountNumber
                                FROM Lead
                                WHERE Id = :recordId];

                Task newTask = CreateLaunchTask(client);

                ZVP_Launch_Campaign__c lord = new ZVP_Launch_Campaign__c();
                lord.ZVP_LaunchId__c = contract.id;
                lord.ZVP_Franchise__c = client.ZVP_Franchise__c;
                lord.ZVP_Franchise_Number__c = client.ZVP_Franchise__r.AccountNumber;
                lord.ZVP_Lead__c = recordId;
                lord.OwnerId = client.OwnerId;
                lord.ZVP_TaskId__c = newTask.Id;

                upsert lord;

                return contract.id;
            }
            when else{
                return null;
            }
        }
    }

    private static Task CreateLaunchTask(Account acc){
        Task newTask =  new Task();
        newTask.OwnerId = acc.OwnerId;
        newTask.WhatId = acc.Id;
        newTask.Subject = 'Launch Order';
        newTask.Type = 'Other';
        newTask.Status = 'In Progress';
        insert newTask;

        return newTask;
    }

    private static Task CreateLaunchTask(Lead ld){
        Task newTask =  new Task();
        newTask.OwnerId = ld.OwnerId;
        newTask.WhoId = ld.Id;
        newTask.Subject = 'Launch Order';
        newTask.Type = 'Other';
        newTask.Status = 'In Progress';
        insert newTask;

        return newTask;
    }

    public class NewLaunchCampaignContract{
        public String id;
        public String campaignName;
        public DateTime createTs;
        public DateTime updateTs;
        public String status;
        public String lastPage;
    }
}