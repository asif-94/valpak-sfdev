/**
 * Created by akantipu on 1/18/2020.
 */

public class vpDynProGeoLocation {
    @AuraEnabled
    public String Street{get;set;}
    @AuraEnabled
    public String PostalCode{get;set;}
    @AuraEnabled
    public String City{get;set;}
    @AuraEnabled
    public String State{get;set;}
    @AuraEnabled
    public String Country{get;set;}
    @AuraEnabled
    public Decimal Latitude{get;set;}
    @AuraEnabled
    public Decimal Longitude{get;set;}

}