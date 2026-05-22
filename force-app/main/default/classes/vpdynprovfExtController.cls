/**
 * Created by akantipu on 7/3/2020.
 */

public with sharing class vpdynprovfExtController {
// This is dynpro PDF Page Controller. This call grid data call and keep in Local variables to 
// shown in PDF Page. 

// pdf Page Parameters
    public String renderType{get; set;}
    public Id recordId{get; set;}
    public String objectName{get; set;}
    public String title{get; set;}
    public String icon{get; set;}
    public String lookupField{get; set;}
    public String ChildRelationshipName{get; set;}
    public String ChildRecordTitleField{get; set;}
    public String ChildRecordFilter{get; set;}
    public String ChildRecordsOrderBy{get; set;}
    public String fieldsToDisplay{get; set;}
    public String mode{get; set;}
// Local Variables
    public Id companylogoId{get;set;}
    public String companylogoURL{get;set;}
    public vpDynProGridData retData{get; set;}
    public List<vpDynProGridCols> cols {get;set;}
    public List<Sobject> data {get;set;}
    public Sobject current {get;set;}
    public Sobject lookup {get;set;}
    public User user {get;set;}


    // Constructor        
    public vpdynprovfExtController() {


        // Collect all Page Parameters  

        String strId = ApexPages.currentPage().getParameters().get('Id');
        if(strId != null){
            recordId = Id.valueof(strId);
            objectName =  recordId.getSObjectType().getDescribe().getName();
        }

        renderType = ApexPages.currentPage().getParameters().get('renderType');
        title = ApexPages.currentPage().getParameters().get('title');
        icon = ApexPages.currentPage().getParameters().get('icon');
        lookupField = ApexPages.currentPage().getParameters().get('lookupField');
        ChildRelationshipName = ApexPages.currentPage().getParameters().get('ChildRelationshipName');
        ChildRecordTitleField = ApexPages.currentPage().getParameters().get('ChildRecordTitleField');
        ChildRecordFilter = ApexPages.currentPage().getParameters().get('ChildRecordFilter');
        ChildRecordsOrderBy = ApexPages.currentPage().getParameters().get('ChildRecordsOrderBy');
        fieldsToDisplay = ApexPages.currentPage().getParameters().get('fieldsToDisplay');
        mode = ApexPages.currentPage().getParameters().get('mode');

        if ( ChildRelationshipName == 'undefined') ChildRelationshipName = null;
        if ( ChildRecordTitleField == 'undefined') ChildRecordTitleField = null;
        if ( ChildRecordFilter == 'undefined') ChildRecordFilter = null;
        if ( ChildRecordsOrderBy == 'undefined') ChildRecordsOrderBy = null;

        /*
        List<ContentDocument> lstLogos = [select Id , title from ContentDocument where title = 'companylogo' limit 1];
        if ( lstLogos.size() > 0) {
            companylogoId = '015q0000000hISP';
            companylogoURL = '/servlet/servlet.FileDownload?file=' + companylogoId;
           // companylogoId = lstLogos[0].id;
           // companylogoURL = '/sfc/servlet.shepherd/document/download/' + companylogoId;
        }

         */
        // VALPAK Custom Logo Code to Show Valpak Small Logo
        document doc = [ select Id, Name   from Document where Name = 'Small Valpak Logo' limit 1];
        companylogoId = doc.id;
        companylogoURL = '/servlet/servlet.FileDownload?file=' + companylogoId;

        if ( recordId != null)
            initMethod();   // Call Read Data method
    }  	// Constructor 

    // pdf page Init method    
    public PageReference initMethod()
    {

        retData = new vpDynProGridData();
        cols = new List<vpDynProGridCols>();
        data = new List<Sobject>();

        // Call get Data to Get Data Dynamically and save in Local Variables       
        retData = vpDynproFormController.getGridData (
                recordId ,
                title,
                icon,
                objectName ,
                lookupField,
                ChildRelationshipName ,  //  Child Relation
                ChildRecordTitleField,		// Child Title Field
                ChildRecordFilter,		// Filter
                ChildRecordsOrderBy,		// Sort
                fieldsToDisplay, // Display Fields
                'Pdf',
                'View' );


        if ( retData != null ){
            cols = retData.lstGCols;
            data = retData.lstGdata;
        }

// Read Current and Lookup Records all Fields
        current = readrecord(objectName, recordId);
        if ( retData.LookupObjectID == recordId)
            lookup = current;
        else
                lookup = readrecord(retData.LookupObject, retData.LookupObjectID);
        // Read Org and Current User Objects Data       
        // org = (Organization) readrecord('Organization', null);
        user = (User) readrecord('User', UserInfo.getUserId());

// Redirect VF Page, if any setup made in vpdynpro Setup
        Apexpages.currentPage().getHeaders().put('content-disposition', 'inline; filename=' + title + '.pdf');
        //if ( retData.dynProSetup.DynPro__Custom_PDF_VF_Page__c == null){
        return null;
        //}
        //else {
        //    return new PageReference('/apex/' + retData.dynProSetup.DynPro__Custom_PDF_VF_Page__c );
        // }

    }  // End of Init

//    public dynprovfExtController(ApexPages.StandardController controller) {

//    }

// Read Object Data With all Feidls Accessable

    public Sobject readrecord( string obj , id recid) {

        String queryStr = 'Select ' +  getAllFieldsForSObjAsStr(obj) ;
        queryStr = queryStr +  ' From ' + obj ;
        if ( recid <> null)
            queryStr = queryStr + ' where id = :recid';
        else
                queryStr = queryStr + ' Limit 1';

        system.debug('Curr Query:' + queryStr);
        List<Sobject> recs = database.query(queryStr);
        system.debug('Curent Records:' + recs);
        if ( recs.size() > 0)
            return recs[0];
        else
                return null;
    }
    // Find all Fields with Read Access in an Object  
    public static String getAllFieldsForSObjAsStr(String sobjectName) {
        return String.join(getAcceessFieldsForSobj(sobjectName), ', ');
    }

    public static List<String> getAcceessFieldsForSobj(String sobjectName) {
        List<String> accessibleFields = new List<String>();
        Map<String, Schema.SobjectField> fields = Schema.getglobalDescribe().get(sobjectName).getDescribe().fields.getMap();
        for (String s : fields.keySet()) {
            if ( fields.get(s).getDescribe().isAccessible() )
                accessibleFields.add(s);
        }
        return accessibleFields;
    }
}