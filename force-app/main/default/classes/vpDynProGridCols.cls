/**
 * Created by akantipu on 1/18/2020.
 */

public class vpDynProGridCols {
    @AuraEnabled  public String label {get;set;}
    @AuraEnabled  public String fieldName {get;set;}
    @AuraEnabled  public String type {get;set;}
    @AuraEnabled  public integer initialWidth {get;set;}
    @AuraEnabled  public boolean editable {get;set;}
    @AuraEnabled  public boolean sortable {get;set;}
	@AuraEnabled  public boolean wrapText {get;set;}
        
    //@AuraEnabled  public object typeAttributes {get;set;}
    @AuraEnabled  public tA typeAttributes {get;set;}
    @AuraEnabled public  cA cellAttributes {get;set;}
    //@AuraEnabled  public String tA {get;set;}


    public  vpDynProGridCols(){
        this.type = 'text';
        this.editable = true;
        this.sortable = true;

    }
    public  vpDynProGridCols(string l, String n, String t, boolean editable){
        t = t.toLowerCase();
        this.label = l;
        this.fieldName = n;
        this.type =  t;
        if ( t.toUpperCase() == 'BOOLEAN')
            this.initialWidth = 60;
        if ( t.toUpperCase() == 'DATETIME')
            this.type = 'date';
        if ( t.toUpperCase() == 'DATE')
            this.type = 'date-local';
        if ( t.toUpperCase() == 'PERCENT')
            this.type = 'number';
        if ( t.toUpperCase() == 'DOUBLE')
            this.type = 'number';
        if ( t.toUpperCase() == 'STRING')
            this.type = 'text';

        //this.editable = false;
        this.editable = editable;
        this.sortable = true;
    }

    public class tA {
        @AuraEnabled  public object label {get;set;}
        @AuraEnabled  public String name {get;set;}
        @AuraEnabled  public String title {get;set;}
        @AuraEnabled  public String currencyCode {get;set;}
        @AuraEnabled  public String target {get;set;}
        @AuraEnabled  public String year {get;set;}
        @AuraEnabled  public String month {get;set;}
        @AuraEnabled  public String day {get;set;}
        @AuraEnabled  public String hour {get;set;}
        @AuraEnabled  public String minute {get;set;}

        @AuraEnabled  public String minimumFractionDigits {get;set;}
		@AuraEnabled  public String maximumFractionDigits {get;set;}
		@AuraEnabled  public String step {get;set;}
		@AuraEnabled public String iconName { get; set; }

        @AuraEnabled  public List<rA> rowActions {get;set;}
        @AuraEnabled  public String menuAlignment {get;set;}
 
    }
    public class cA {
        @AuraEnabled public String iconName { get; set; }
        @AuraEnabled public String iconLabel { get; set; }
        @AuraEnabled public String iconPosition { get; set; }
        @AuraEnabled public String iconAlternativeText { get; set; }
    }
    public class rA {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String iconName { get; set; }
        @AuraEnabled public String name { get; set; }

    }
    public class lA {
        @AuraEnabled public String fieldName { get; set; }
    }
}