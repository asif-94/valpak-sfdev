public with sharing class LifeEventZipsController {
    
    //max update date
    @AuraEnabled(cacheable=true)
    public static Date getUpdateDate(){
        date updDate;
        try {
            AggregateResult[] agg = [ SELECT MAX(ZVP_Data_Last_Updated__c) ZVP_Data_Last_Updated__c
                                    FROM ZVP_Zip_Code__c 
                                    WHERE ZVP_Data_Last_Updated__c <> null]; 
            for(AggregateResult a : agg){
                updDate = (date)a.get('ZVP_Data_Last_Updated__c');
            }
            return updDate;
        } catch (Exception e) { return null;
        }
    } 
    
    
    //DMA
    @AuraEnabled(cacheable=true)
    public static List<sObject> getDmaOptions(){
        try {
            AggregateResult[] agg = [ SELECT ZVP_DMA_Name__c
                                    FROM ZVP_Zip_Code__c 
                                    GROUP BY ZVP_DMA_Name__c
                                    ORDER BY ZVP_DMA_Name__c]; 
            return agg;
        } catch (Exception e) { return null;
        }
    } 

    //State
    @AuraEnabled(cacheable=true)
    public static List<sObject> getStateOptions(){
        try {           
            AggregateResult[] agg = [ SELECT ZVP_State__c
                                    FROM ZVP_Zip_Code__c 
                                    GROUP BY ZVP_State__c
                                    ORDER BY ZVP_State__c];           
            return agg;
        } catch (Exception e) { return null;
        }
    } 

    //Franchise
    @AuraEnabled(cacheable=true)
    public static List<Franchise> getFranchiseOptions(){
        try {
            List<Franchise> franList = new list<Franchise>();
             
            AggregateResult[] agg = [ SELECT ZVP_Franchise__c, MAX(ZVP_Franchise_ID__c) ZVP_Franchise_ID__c, MAX(ZVP_Franchise_Name__c) ZVP_Franchise_Name__c
                                    FROM ZVP_Zip_Code__c 
                                    GROUP BY ZVP_Franchise__c
                                    ORDER BY MAX(ZVP_Franchise_Name__c)]; 
            
            for(AggregateResult a : agg){
                Franchise d = new Franchise();
                d.FranchiseOption = a.get('ZVP_Franchise_Name__c') + ' [' + a.get('ZVP_Franchise_ID__c') + ']'  ;
                d.Franchise = (Id)a.get('ZVP_Franchise__c');
                d.FranchiseId = (string)a.get('ZVP_Franchise_ID__c');
                d.FranchiseName = (string)a.get('ZVP_Franchise_Name__c');
                franList.add(d);
            }
            return franList;
        } catch (Exception e) { return null;
        }
    } 

    //County - State is required first
    @AuraEnabled
    public static List<sObject> getCountyOptions(List<String> stateList){
        try {
            
            AggregateResult[] agg = [ SELECT ZVP_County_Name__c
                                    FROM ZVP_Zip_Code__c 
                                    WHERE ZVP_State__c IN: stateList
                                    GROUP BY ZVP_County_Name__c
                                    ORDER BY ZVP_County_Name__c]; 
            
            return agg;
        } catch (Exception e) { return null;
        }
    } 

    //City - State is required first
    @AuraEnabled
    public static List<sObject> getCityOptions(List<String> stateList){
        system.debug('city called');
        //temp testing
        for(string s : stateList){
            system.debug('state: ' + s);
        }

        try {
            
            AggregateResult[] agg = [ SELECT ZVP_City__c
                                    FROM ZVP_Zip_Code__c 
                                    WHERE ZVP_State__c IN: stateList
                                    GROUP BY ZVP_City__c
                                    ORDER BY ZVP_City__c]; 
            
            return agg;
        } catch (Exception e) { return null;
        }
    } 

    //CBSA
    @AuraEnabled(cacheable=true)
    public static List<sObject> getCbsaOptions(){
        try {
            
            AggregateResult[] agg = [ SELECT ZVP_CBSA__c
                                    FROM ZVP_Zip_Code__c 
                                    GROUP BY ZVP_CBSA__c
                                    ORDER BY ZVP_CBSA__c]; 
            
            return agg;
        } catch (Exception e) { return null;
        }
    } 

    public class Franchise {
        @AuraEnabled public String FranchiseOption { get; set; }
        @AuraEnabled public Id Franchise { get; set; }
        @AuraEnabled public String FranchiseID {get; set;} 
        @AuraEnabled public String FranchiseName { get; set; }
    }

}