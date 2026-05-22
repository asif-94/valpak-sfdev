/**
 * Created by akantipu on 1/18/2020.
 */

public class vpDynProGridData {

    @AuraEnabled  public Id LookupObjectID{get;set;}
    @AuraEnabled  public String LookupObject{get;set;}
    @AuraEnabled  public String ChildRecordFilterNew{get;set;}
    @AuraEnabled  public ZVP_vpDynPro_Setup__mdt dynProSetup{get;set;}
    @AuraEnabled  public List<ZVP_vpDynPro_Setup__mdt> subCompsSetup{get;set;}
    @AuraEnabled  public List<vpDynProGridTab> lstTabData {get;set;}
    @AuraEnabled  public List<Sobject> lstGdata {get;set;}
    @AuraEnabled  public List<vpDynProGridCols> lstGCols {get;set;}
    @AuraEnabled  public List<vpDynPromapMarker> mapMarkers {get;set;}
    @AuraEnabled  public List<vpDynProTimerData> timerData {get;set;}

    public vpDynProGridData(){
        this.dynProSetup = new ZVP_vpDynPro_Setup__mdt();
        this.lstTabData = new List<vpDynProGridTab>();
        this.lstGdata = New List<Sobject>();
        this.lstGCols = New List<vpDynProGridCols>();
        this.mapMarkers = New List<vpDynPromapMarker>();
        this.timerData = New List<vpDynProTimerData>();
    }
}