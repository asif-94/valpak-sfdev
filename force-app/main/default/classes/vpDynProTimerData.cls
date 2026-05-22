/**
 * Created by akantipu on 1/18/2020.
 */

public class vpDynProTimerData {
    @AuraEnabled  public integer index {get;set;}
    @AuraEnabled  public String	Title {get;set;}
    @AuraEnabled  public Long myDateTime {get;set;}
    @AuraEnabled  public String	showCounter {get;set;}
    @AuraEnabled  public Integer Days {get;set;}
    @AuraEnabled  public Integer Hours {get;set;}
    @AuraEnabled  public Integer Minutes {get;set;}
    @AuraEnabled  public Integer Seconds {get;set;}
    @AuraEnabled  public Integer distance {get;set;}
    @AuraEnabled  public Boolean upwardMode {get;set;}
    public vpDynProTimerData(){
        this.showCounter = '';
        this.Days = 0;
        this.Hours = 0;
        this.Minutes = 0;
        this.Seconds = 0;
        this.distance = 0;
        this.upwardMode = false;
    }
}