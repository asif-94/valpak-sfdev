/**
 * Created by akantipu on 1/18/2020.
 */

public class vpDynProGridErrors {
    @AuraEnabled  public List<GridError> errors {get;set;}

    public class GridError{
        @AuraEnabled  public Id Id {get;set;}
        @AuraEnabled  public String message {get;set;}
        @AuraEnabled  public List<String> messages {get;set;}
        @AuraEnabled  public String code {get;set;}
        @AuraEnabled  public String title {get;set;}

    }
}