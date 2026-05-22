/**
 * Created by akantipu on 1/18/2020.
 */

public  class vpDynPromapMarker {
    @AuraEnabled
    public String icon{get;set;}
    @AuraEnabled
    public String title{get;set;}
    @AuraEnabled
    public String description{get;set;}
    @AuraEnabled
    public vpDynProGeoLocation location{get;set;}
}