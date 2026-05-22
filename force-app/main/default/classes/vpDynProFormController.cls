public without sharing class vpDynProFormController {
    // DynPro Form Controller Class
    // VP DynPro is Developed by Adi K and deliver to Valpak
    // This Latest Version Support Grid In-line Edit
 
    @AuraEnabled
    public static vpDynProGridErrors savegridData( List<Sobject> oldData,
            // Map<id,Sobject> oldDatamap,
            Map<Id,Sobject> updatedDatamap,
            // List<Sobject> draftValues,
            String sObjectName,
            String ChildRecordTitleField,
            String fieldsToDisplay,
            ZVP_vpDynPro_Setup__mdt mdsetup ){
        system.debug('Old Data:' + oldData);
        // system.debug('Old Data Map:' + oldDatamap);
        system.debug('Updated Records:' + updatedDatamap);
        // system.debug('draftValues:' + draftValues);
        system.debug('fieldsToDisplay:' + fieldsToDisplay);


        String tObjName =  oldData[0].id.getSobjectType().getDescribe().getName();
        system.debug('tObjName:' + tObjName);

        List<SObject> lstUpdates = new List<SObject>();
        vpDynProGridErrors returnErors = new vpDynProGridErrors();
        List<vpDynProGridErrors.GridError> lstErr = new List<vpDynProGridErrors.GridError>();

        //system.debug('picklistFields:' +picklistFields);
        for ( Id idkey: updatedDatamap.keySet()){
            Sobject newdata = updatedDatamap.get(idkey);

            lstUpdates.add(newdata);
        }

        try{

            Database.SaveResult[] srList = Database.update(lstUpdates, mdsetup.Grid_All_or_Nothing__c);

            // Iterate through each returned result
            Integer index = -1;
            for (Database.SaveResult sr : srList) {
                system.debug('Save Result:' + sr);
                index++;
                if (sr.isSuccess()) {
                    // Operation was successful, so get the ID of the record that was processed
                    System.debug('Successfully Updated ID: ' + sr.getId());
                } else {
                    // Operation failed, so get all errors
                    vpDynProGridErrors.GridError errmsg = new vpDynProGridErrors.GridError();
                    errmsg.id = lstUpdates[index].Id;
                    errmsg.messages = new List<String>();

                    for (Database.Error err : sr.getErrors()) {
                        System.debug('The following error has occurred.');
                        System.debug(err.getStatusCode() + ': ' + err.getMessage());
                        System.debug('fields that affected this error: ' + err.getFields());

                        errmsg.messages.add(err.getMessage());
                        //  errmsg.code =  err.getStatusCode() + '';
                        // errmsg.message = err.getMessage();


                    }   // All Errors
                    //errmsg.title =  (String) lstUpdates[index].get(ChildRecordTitleField);
                    errmsg.title =  String.valueOf(lstUpdates[index].get(ChildRecordTitleField));
                    lstErr.add( errmsg);
                }   // Error
            }   // Save Results

        }
        catch (exception e){

            vpDynProGridErrors.GridError errmsg = new vpDynProGridErrors.GridError();
            //errmsg.id = lstUpdates[0].Id;
            List<String> msgs = new List<String>();
            msgs.add(e.getMessage());
            errmsg.messages = msgs;
            lstErr.add( errmsg);
            // throw new AuraHandledException( e.getMessage());
        }

        returnErors.errors = lstErr;
        system.debug('Grid Errors Apex:' + returnErors);
        return returnErors;
    }

    @AuraEnabled    (cacheable=true)
    public static boolean checkValidLicense (){
        return true;

    }

    //@AuraEnabled      (cacheable=true)
    @AuraEnabled
    public static vpDynProGridData getGridData ( Id recordId,
            String title,
            String icon,
            String sObjectName,
            String lookupField,
            String ChildRelationshipName,
            String ChildRecordTitleField,
            String ChildRecordFilter,
            String ChildRecordsOrderBy,
            String fieldsToDisplay,
            String Style,
            String mode )

    {
        system.debug('recordId:' + recordId);
        system.debug('sObjectName:' + sObjectName);
        system.debug('lookupField:' + lookupField);
        system.debug('ChildRelationshipName:' + ChildRelationshipName);
        system.debug('ChildRecordTitleField:' + ChildRecordTitleField);
        system.debug('ChildRecordFilter:' + ChildRecordFilter);
        system.debug('ChildRecordsOrderBy:' + ChildRecordsOrderBy);
        system.debug('fieldsToDisplay:' + fieldsToDisplay);
        system.debug('Style:' + Style);
        system.debug('mode:' + mode);

        Map<String, fieldInfo> mapFldInfo   = new Map<String, fieldInfo>();

        lookupField = lookupField.replaceAll(' ', '').toUpperCase();
        if ( ChildRelationshipName <> null)
            ChildRelationshipName = ChildRelationshipName.replaceAll(' ', '').toUpperCase();
        if ( String.isNotEmpty(ChildRecordTitleField ))
            ChildRecordTitleField = ChildRecordTitleField.replaceAll(' ', '').toUpperCase();
        fieldsToDisplay = fieldsToDisplay.replaceAll(' ', '').toUpperCase();

        // recordId Passed from Flow or Community did not have sObject, so Find SObject From Id
        if ( recordId <> null )
            sObjectName = recordId.getSobjectType().getDescribe().getName();

        // For Home Page Component SObject and RecordId will be Default to User and UserId
        String setupLookupObject;
        if ( sObjectName == null ) {
            sObjectName = 'User';
            recordId = UserInfo.getUserId();
            system.debug('recordId:' + recordId);
            system.debug('sObjectName:' + sObjectName);
            setupLookupObject = 'Home';
        }
        else {
            setupLookupObject = sObjectName;
        }
        // Find the Name Space Name for the Current Org
        string nsp = [SELECT NamespacePrefix FROM Organization].NamespacePrefix;
        system.debug('NamespacePrefix:' + nsp);

        // Initialize Variables
        vpDynProGridData retData = new vpDynProGridData();

        Set<Id> Ids = New Set<Id>();
        List<queryObj> lstfromObject = new List<queryObj>();
        String errhelptext = '';
        Boolean error = true;
        Boolean custom_data = false;

        List<ZVP_vpDynPro_Setup__mdt> lstSetup = new List<ZVP_vpDynPro_Setup__mdt>();
        retData.subCompsSetup = new List<ZVP_vpDynPro_Setup__mdt>();
        // Find MetaData Record, if Exist
        try{
            lstSetup = [Select DeveloperName, Label, ObjectName__c,
                MapZoomLevel__c,
                MaxRows__c,
                Records_Per_Page__c,
                Auto_Refresh__c,
                Custom_Apex_Data_Class__c,
                Map_List_View__c,
                Grid_Height__c,
                New_Button_Object__c,
                No_Records_Message__c,
                Grid_All_or_Nothing__c,
                Grid_Fields_Editable_Control__c,
                Grid_Fields_Widths__c,
                Grid_Columns_Wrap_Text_Control__c,
                Title_Text_Color__c,
                Hide_View_Button__c,
                Lazy_View__c,
                Hide_Copy_to_Clipboard__c,
                Show_Pdf_Button__c,
                Custom_PDF_VF_Page__c,
                URL_to_Child_Relation__c,
                Deactivate__c,
                Show_Search_Option__c, 
                Show_Popup_Message__c, 
                Popup_Message_Text__c,
                Wrap_Text_Max_Lines__c,
                Hide_Component_View__c,
                Alert_Toast_Type__c,
                Alert_Toast_Mode__c
            from ZVP_vpDynPro_Setup__mdt
            where Label = :title
            and ObjectName__c = :setupLookupObject];
        }
        catch (Exception e){
            throw new AuraHandledException('vpDynPro Setup Custom metadata type permission missing' +
                    'Contact your system Administrator.') ;

        }

        if ( lstSetup.size() > 0) {
            retData.dynProSetup = lstSetup[0];
            if ( retData.dynProSetup.Records_Per_Page__c == null)
                retData.dynProSetup.Records_Per_Page__c = 0;
            if ( retData.dynProSetup.Auto_Refresh__c == null)
                retData.dynProSetup.Auto_Refresh__c = 0;
            if (retData.dynProSetup.Custom_Apex_Data_Class__c <> null)
                custom_data = true;            // retrive custom Data
            // when Deactivate this Component setup Just Return blank
            if ( retData.dynProSetup.Deactivate__c){
                return retData;
            }
            // Read Sub Components, If any           
            retData.subCompsSetup = [Select  DeveloperName, Label, ObjectName__c,
                MapZoomLevel__c,
                MaxRows__c,
                Records_Per_Page__c,
                Auto_Refresh__c,
                Custom_Apex_Data_Class__c,
                Map_List_View__c,
                Grid_Height__c,
                New_Button_Object__c,
                No_Records_Message__c,
                Grid_All_or_Nothing__c,
                Grid_Fields_Editable_Control__c,
                Grid_Fields_Widths__c,
                Grid_Columns_Wrap_Text_Control__c,
                Title_Text_Color__c,
                Hide_View_Button__c,
                Lazy_View__c,
                Hide_Copy_to_Clipboard__c,
                Show_Pdf_Button__c,
                Custom_PDF_VF_Page__c,
                URL_to_Child_Relation__c,
                Deactivate__c,
                Show_Search_Option__c,
                SP02_SubComp_IconName__c,
                SP03_SubComp_Columns__c, 
                SP04_SubComp_Mode__c,
                SP05_SubComp_Lookup_Field_Name__c,
                SP06_SubComp_Child_Relationship_Names__c,
                SP07_SubComp_Field_Names__c,
                SP08_Sub_Comp_Child_Record_field_Name__c,
                SP09_SubComp_Filter_criteria__c,
                SP10_SubComp_Sort_Order__c,
                SP11_Sub_Comp_Style__c , 
                Show_Popup_Message__c, 
                Popup_Message_Text__c,
                Wrap_Text_Max_Lines__c,
                Hide_Component_View__c,
                Alert_Toast_Type__c,
                Alert_Toast_Mode__c
            from ZVP_vpDynPro_Setup__mdt
            where SP00_Parent_Setup_Name__c = :retData.dynProSetup.DeveloperName
            and DeveloperName <> :retData.dynProSetup.DeveloperName
            order by DeveloperName
            ];
        }
        else {
            system.debug('No Custom Metadata record Found:' + title + setupLookupObject );
        }

        // Step 1: Check If Lookup Field Exist , if Not Show List of IDs
        // Validate the Lookup Field Exits and Accessible

        if ( getFieldInfo( mapFldInfo, sObjectName , lookupField) == null) {
            throw new AuraHandledException(' Lookup Field ' + lookupField +
                    ' is Not Found. Use one the following or Formula Field with ID from Parent(s).' +
                    getIDFieldNames(sObjectName)) ;

        }

        // Step 2: Find the Lookup Id Value and See if Target Object is Accessable
        //  getTargetLookupId( retData, sObjectName, lookupField, recordId, ChildRecordFilter);

        String wh = ChildRecordFilter;

        String queryStrId = 'SELECT  '  + lookupField ;

        List<String> lstvar = findBindVariables(wh);
        if ( wh != null)
            wh = wh.replaceAll('::', '');     // Remove all : first and Replace Values
        // For all Variables
        for (String s: lstVar) {
            //if (!isFieldExist(sObj,s) )
            if ( getFieldInfo( mapFldInfo, sObjectName , s) == null  )
                throw new AuraHandledException(' Lookup Target Object: ' + sObjectName + ' Field: ' + s +
                        ' is Not Exists. Check your Field Name.');
            if ( !getFieldInfo( mapFldInfo, sObjectName , s).access )
                throw new AuraHandledException(' Lookup Target Object: ' + sObjectName + ' Field: ' + s +
                        ' is NotAccessible. Contact your System Admin.');
            queryStrId = queryStrId + ' , ' + s;
        }

        //Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(sObj).getDescribe();
        //Map<String, Schema.SobjectField> fields = R.fields.getMap();

        queryStrId = queryStrId +  ' From ' + sObjectName + ' where id = :recordId';

        system.debug('Query Curr:' + queryStrId);
        try {
            List<Sobject> lstCurr = database.query(queryStrId);
            system.debug('Target Id List:' + lstCurr);
            if ( lstCurr.size() > 0){
                system.debug('Target Field ID:' + vpDynProUtils.getValuefromSObject(lstCurr[0],lookupField));
                if ( vpDynProUtils.getValuefromSObject(lstCurr[0],lookupField) <> null) {
                    Id targetId = (ID) vpDynProUtils.getValuefromSObject(lstCurr[0],lookupField);
                    retData.LookupObject = targetId.getSObjectType().getDescribe().getName();
                    retData.LookupObjectID = targetId;
                    for (String s : lstVar) {  // Replace Dynamic Values
                        // system.debug('Dyn Field Type:' + fields.get(s).getDescribe().getType().name());
                        if ( lstCurr[0].get(s) == null)
                            wh = wh.replaceAll(s, 'null');
                        else if (getFieldInfo( mapFldInfo, sObjectName , s).DataType == 'DATE')
                            wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s)).Replaceall(' 00:00:00', ''));
                        else if (getFieldInfo( mapFldInfo, sObjectName , s).DataType == 'DATETIME')
                            wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s)).Replaceall(' ', 'T') + 'Z');
                        else if (getFieldInfo( mapFldInfo, sObjectName , s).DataType != 'STRING')
                            wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s)));
                        else
                                wh = wh.replaceAll(s, '\'' + String.valueOf(lstCurr[0].get(s)) + '\'');
                    }  // Replace Dyn Value
                }   // Target Id Found
            }  // List Found Record
        }
        catch (Exception e) {
            throw new AuraHandledException('Target Lookup Field Fecth went wrong: '
                    + e.getMessage());
        }
        finally {
            // Something executed whether there was an error or not
        }

        retData.ChildRecordFilterNew = wh;

        String tObjName = retData.LookupObject;
        if ( tObjName == null) return retData;  // No Target Data

        system.debug(tObjName);
        if ( !getFieldInfo( mapFldInfo, tObjName , 'ID').access )
            throw new AuraHandledException(' Lookup Target Object ' + tObjName +
                    ' is NotAccessible. Contact your System Admin.');

        // Find the Custom Data from Customer Apex Class, If any
        List<SObject> lstCustomData = new List<SObject>();
        if ( custom_data){
            Type t;

            t = Type.forName(nsp,retData.dynProSetup.Custom_Apex_Data_Class__c);
            ZVP_Custom_data_Interface_Class cdi = (ZVP_Custom_data_Interface_Class)t.newInstance();
            if ( cdi == null)
                throw new AuraHandledException(' Custom Data Plug-in  ' + retData.dynProSetup.Custom_Apex_Data_Class__c +
                        ' failed to Use.');

            lstCustomData = cdi.getData(sObjectName,recordId,
                    retData.LookupObject,
                    retData.LookupObjectID, retData.dynProSetup.DeveloperName);       // Pass Immediate Str Param 1
            if ( lstCustomData.size() == 0) return retData;  // No Target Custom Data

            Id targetId = (ID) lstCustomData[0].get('Id');
            retData.LookupObject = targetId.getSObjectType().getDescribe().getName();
            tObjName = retData.LookupObject;
        }


        //Step 3: Start With Lookup Object and Lookup Field and Id
        Ids.add(retData.LookupObjectID);
        lstfromObject.add(new queryObj(tObjName, 'Id', 'ID',null) );
        //Step 4: Add Additional Object If Neeeded from Child Relations, After Validating
        string o = tObjName;
        if ( !String.isBlank(ChildRelationshipName)) {
            for(String childRelName: ChildRelationshipName.split(';')) {
                errhelptext = '';
                error = true;       // Start with Error till Find Relation in List
                //Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(o).getDescribe();
                for ( Schema.ChildRelationship cr: Schema.getGlobalDescribe().get(o).getDescribe().getChildRelationships()) {
                    if (cr.getRelationshipName() == null) continue;
                    if ( childRelName == '*' || cr.getRelationshipName().containsIgnoreCase(childRelName))
                        errhelptext = errhelptext + '\n' + cr.getRelationshipName();
                    if ( cr.getRelationshipName() <> childRelName) continue;
                    system.debug(cr.getRelationshipName() + ':' + cr.getChildSObject());
                    system.debug('Obj Desc:' + cr.getChildSObject().getDescribe());
                    system.debug('Obj' + cr);
                    system.debug('Obj Field' + cr.getField());
                    lstfromObject.add(new queryObj(cr.getChildSObject().getDescribe().getName(),
                            cr.getField().getDescribe().getName(),
                            'Id',
                            null));
                    o = cr.getChildSObject().getDescribe().getName();
                    error = false;  // Relation found so No Error
                }
                if (error)
                    throw new AuraHandledException('Invalid Relation Ship Name for Object: '
                            + o + '\n Use One of the Relation Name' + errhelptext) ;

            }       // Child Relations
        }       // Child Rel given
        //Step 5: Set Last Relation flag and Display Fields, Filters to Last Record
        lstfromObject[lstfromObject.size()-1].last = true;
        // If Last Lookup Field is NOT Dsiplay List Add to List
        // if ( !fieldsToDisplay.contains(lookupField))
        //         fieldsToDisplay = lookupField + ',' + fieldsToDisplay;

        // Add Child Field Title Name, to Display List except Grid
        if (!fieldsToDisplay.split(',').contains(ChildRecordTitleField) &&
                String.isNotEmpty(ChildRecordTitleField ) ){
            fieldsToDisplay = fieldsToDisplay + ',' + ChildRecordTitleField;
        }
        fieldsToDisplay = fieldsToDisplay.toUpperCase();
        lstfromObject[lstfromObject.size()-1].selectCols = fieldsToDisplay;

        //Step 6: Assign Child Record Fileters to corresponding Child Relations, If any
        // If only One Relation then Assign to Last Child Object
        Integer lineIndex = 1;  // Skip Parent
        if (retData.ChildRecordFilterNew <> null &&
                retData.ChildRecordFilterNew.contains(';')){
            for(String wh2: retData.ChildRecordFilterNew.split(';'))
                lstfromObject[lineIndex++].WhereCond = wh2;
        }
        else        // Assign to Last Child Filter when Only One Filter or null
                lstfromObject[lstfromObject.size()-1].WhereCond = retData.ChildRecordFilterNew;

        //Step 7: Now Query Data by Each Object with Selection Colums and Filters       
        String queryStr;
        String Final_Object;
        String Final_Display_cols;
        for ( queryObj qobj: lstfromObject) {
            system.debug('QObj:' + qobj);
            // If any One Field on selection did not exists in Schema Show ID Fields

            for ( String st1: qobj.selectcols.split(','))  {
                //if (!isFieldExist(qobj.objName,st1))
                if ( getFieldInfo(mapfldInfo, qobj.objName,st1) == null )
                    throw new AuraHandledException(st1 + ' is NOT a valid field on Object: ' + qobj.ObjName + '\n' +
                            'Use the Following Fields:' + getFields(qobj.objName,st1)) ;
                if ( ! getFieldInfo(mapfldInfo, qobj.objName,st1).Access ) continue;

                ///if ( !isFieldAccessible(qobj.objName, st1)) continue;
                // throw new AuraHandledException(st1 + ' is NOT a Accessible field on Object: ' + qobj.ObjName) ;

            }

            system.debug('IDs:' + Ids);
            if ( Ids.size() == 0) continue;

            //List<Id> lstIds = New List<Id>(Ids);
            //id fid = lstIds[0];

            system.debug('Qobj' + qobj);
            String lookupfld = qobj.selectcols;
            Set<String> accessibleFields = new Set<String>();
            Set<String> NotaccessibleFields = new Set<String>();

            retData.lstGCols.clear();
            retData.lstGdata.clear();
            retData.lstTabData.clear();
            accessibleFields.clear();
            NotaccessibleFields.clear();


            //  Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(qobj.ObjName).getDescribe();
            //  Map<String, Schema.SobjectField> fields = R.fields.getMap();

            // For Each Field in the Selection Object Check it if it Accessable
            Map<string,string> selmap = new Map<String,String>();
            for ( String st1: qobj.selectcols.split(','))
                selmap.put(st1.toUpperCase(),st1);

            for (String s : selmap.keySet()) {
                //if (selmap.get(s.toUpperCase()) != null )  {

                if ( getFieldInfo( mapFldInfo, qobj.ObjName , s).Access )
                    accessibleFields.add(s);
                else
                        NotaccessibleFields.add(s);
                //}   // Field from Show List

            }  // Fields Loop



            system.debug('Accessable:' + accessibleFields);
            system.debug('NOT Accessable:' + notaccessibleFields);

            // Prepare SOQL Query with Dynamic Table and Filters
            queryStr= 'SELECT '  ;
            //if (fieldsToDisplay.toUpperCase().contains('ID') == false )
            //      queryStr  = queryStr + 'ID,' ;
            QueryStr = QueryStr +  qobj.selectCols;
            queryStr  = queryStr +   ' from ' + qobj.objName ;
            queryStr  = queryStr + ' where ' + qobj.filterField + ' In :Ids' ;
            if (qobj.WhereCond <> null && qobj.WhereCond <> '')
                queryStr  = queryStr + ' and ' +  qobj.WhereCond;
            if (qobj.last && ChildRecordsOrderBy != null && ChildRecordsOrderBy <> '')
                queryStr  = queryStr + ' Order By ' +  ChildRecordsOrderBy;

            if (qobj.last & retData.dynProSetup.MaxRows__c > 0)
                queryStr  = queryStr + ' Limit ' + String.valueOf(retData.dynProSetup.MaxRows__c);

            System.debug('Query:' + queryStr);


            try {
                List<SObject> lstSo = Database.query(queryStr);
                //retData.lstGdata = convertSo_To_dynproObjData(lstSo);
                retData.lstGdata = lstSo;


                system.debug('Lst Data:' + retData.lstGdata);
                Ids.clear(); // Clear Ids and Add New Ids for Next Query

                for ( SObject so: retData.lstGdata)
                    ids.add(so.id);
                // For Last Qty Results Add to Grid Tab List so Tab,Stack, Accordon Can Display
                if  (qobj.last){
                    Final_Object = qobj.ObjName;
                    Final_Display_cols = qobj.selectcols;
                }   // Last Query
            }
            catch (Exception e) {
                throw new AuraHandledException('Data Query went wrong. Please Check Filters, Sort: [ ' + queryStr + ' ] '
                        + e.getMessage());
            }
            finally {
            }

        }   // for each Query Object

        if ( lstCustomData.size() > 0) {
            Final_Object = retData.LookupObject;
            retData.lstGdata = lstCustomData;
        }

        if ( retData.lstGdata.size() == 0) return retData;  // No Data Found 

        //------- Final Data Table Process and Prepare Timer Data Table-------//
        Integer row = 0;
     //   system.debug('Final Data:' + JSON.serialize(retData.lstGdata));

        for ( SObject so: retData.lstGdata) {
            SObject s = so;
            vpDynProGridTab dt = new vpDynProGridTab();
            dt.index = row++;
            dt.fid = s.id;
            dt.tObjName = Final_Object;
            try{
                dt.name = (String) s.get(ChildRecordTitleField);
                if ( dt.name == null)
                    dt.name = 'null';
            }
            catch (Exception e) {
                throw new AuraHandledException('Fetch Child Record Title Field Failed: ' + ChildRecordTitleField + ':'
                        + e.getMessage());
            }

            retData.lstTabData.add(dt);

            //--------Each Lookup Feild Id Add '/' before to to make URL Link for Grid
            if ( Style == 'Grid'){
                for ( String f: fieldsToDisplay.split(',')){
                    if ( f.contains('.')){
                        // Set Lookup Field Id Value with '/ID'  so it will work as link in URL
                        system.debug('Fld Lookup Field: ' + f);
                        Object oVal =  vpDynProUtils.AddUrltoSObjectVal(s,  vpDynProUtils.getIdFieldNameForLookup(f));
                    }
                }   // Each Field       
            }   // Grid Style

            if ( Style == 'Timer'){

                vpDynProTimerData locTimer = new vpDynProTimerData();

                locTimer.index = dt.index;
                locTimer.Title = (String) s.get(ChildRecordTitleField);
                locTimer.myDateTime = 0;
                for ( String f: fieldsToDisplay.split(',')){
                    try{

                        if (getFieldInfo( mapFldInfo , Final_Object, f).DataType  == 'DATETIME') {
                            DateTime dtime = (DateTime) vpDynProUtils.getValuefromSObject(s,f);

                            if ( dtime != null)
                                locTimer.myDateTime = dtime.getTime();
                        }       // Date Time

                        if ( getFieldInfo( mapFldInfo , Final_Object, f).DataType  == 'DATE') {
                            Date d = (Date) vpDynProUtils.getValuefromSObject(s,f);
                            if ( d != null) {
                                Datetime d2t = DateTime.newInstance(d.year(), d.month(), d.day());
                                locTimer.myDateTime = d2t.getTime();
                            }
                        }  // Date Field
                    }
                    catch (Exception e) {
                        throw new AuraHandledException('Fetch Field Failed: ' + f + ':'
                                + e.getMessage());
                    }

                }       // All Display Fields
                system.debug('Loc timer:' + locTimer);
                if ( locTimer.myDateTime != 0)
                    retData.timerData.add(locTimer);
            }       // Timer Style
        }       // List of Final Data



        //-------- Fill Column Definitions for Grid ----------//
        Map<string,string> selmap = new Map<String,String>();
        for ( String st1: Final_Display_cols.split(','))
            selmap.put(st1.toUpperCase(),st1);

        List<String> colInitWidths = new List<String>();
            if ( retData.dynProSetup.Grid_Fields_Widths__c <> null){
                colInitWidths = retData.dynProSetup.Grid_Fields_Widths__c.split(',');
            }
/*
        // Add View Rewcord Button-Icon as a First Column 
            vpDynProGridCols nc0 =  new vpDynProGridCols();
            nc0.typeAttributes = new vpDynProGridCols.tA();
            nc0.cellAttributes = new vpDynProGridCols.cA();
            nc0.fieldName = 'ViewRecord';
            nc0.type = 'button';
            nc0.initialWidth = 5;
            //nc0.typeAttributes.name = 'View';
            nc0.cellAttributes.iconName = 'utility:preview';
            retData.lstGCols.add(nc0);
*/


        Integer index = -1;
        Boolean coleditsetup;
        for (String s : selmap.keySet()) {
            // if (selmap.get(s.toUpperCase()) == null )  continue;

            // Find If the Column Need to be Editable from Setup
            index++;

            if ( retData.dynProSetup.Grid_Fields_Editable_Control__c == null)
                coleditsetup = (mode == 'Edit') ;
            else {
                if ( retData.dynProSetup.Grid_Fields_Editable_Control__c.mid(index,1) == '1')
                    coleditsetup = true;
                else
                        coleditsetup = false;
            }

            vpDynProGridCols nc = new vpDynProGridCols(getFieldInfo( mapFldInfo, Final_Object , s).finalLabeldName,
                    getFieldInfo( mapFldInfo, Final_Object , s).finalFieldName,
                    getFieldInfo( mapFldInfo, Final_Object , s).type.toLowerCase(),
                    coleditsetup);

            nc.typeAttributes = new vpDynProGridCols.tA();
            nc.cellAttributes = new vpDynProGridCols.cA();

            // assign Initial Width for Each Grid Column
			if ( colInitWidths.size() > 0 && colInitWidths.size() > index ){
				nc.initialWidth = Integer.valueOf( colInitWidths[index].trim() );
			}
			// Assign Text Wrap Flag for Each Column, Set Wrap ON when Flag is 'W'
			if ( retData.dynProSetup.Grid_Columns_Wrap_Text_Control__c <> null){
				if ( retData.dynProSetup.Grid_Columns_Wrap_Text_Control__c.toUpperCase().mid(index,1) == 'W')
					nc.wrapText = true;
			}

            String fieldType = '';

            fieldType = getFieldInfo( mapFldInfo, Final_Object , s).type;
            //nc.type = getFieldInfo( mapFldInfo, Final_Object , s).type.toLowerCase();
            //nc.label = getFieldInfo( mapFldInfo, Final_Object , s).finalLabeldName;
            //nc.fieldName = getFieldInfo( mapFldInfo, Final_Object , s).finalFieldName;
            if ( s.contains('.')) { // Lookup Field

                //if ( Style == 'Pdf') Continue;        // No Lookup Fields in List 

                nc.fieldName = getFieldInfo( mapFldInfo, Final_Object , s).finalLookupName;
                nc.type = 'url';
                nc.editable = false ;
                // When Grid Editable Control Flag is N(No Lookup) or Pdf then Change URL->Text
                if ( ( retData.dynProSetup.Grid_Fields_Editable_Control__c <> null &&
                        retData.dynProSetup.Grid_Fields_Editable_Control__c.mid(index,1) == 'N' ) ||
                        Style == 'Pdf' ){
                    nc.fieldName = getFieldInfo( mapFldInfo, Final_Object , s).finalFieldName;
                    nc.type = 'text';
                    system.debug('Grid Col No Lookup:' + nc);
                }
                else {
                    vpDynProGridCols.lA labelObj = new vpDynProGridCols.lA();
                    labelObj.fieldName = getFieldInfo( mapFldInfo, Final_Object , s).finalFieldName;
                    nc.typeAttributes = new vpDynProGridCols.tA();
                    nc.typeAttributes.label = (object) labelObj;
                }


            }
            else {
                //fieldType = fields.get(s).getDescribe().getType().name();

                //nc.label = fields.get(s).getDescribe().getLabel();
                //nc.fieldName = fields.get(s).getDescribe().getName();
                //nc.type = fields.get(s).getDescribe().getType().name();
                nc.editable = mode == 'Edit' &&
                        getFieldInfo( mapFldInfo , Final_Object, s).updatable &&
                        coleditsetup ;
            }


            if ( fieldType == 'CURRENCY') {

                nc.typeAttributes.currencyCode = UserInfo.getDefaultCurrency();
            }
            //if (fields.get(s).getDescribe().getType().name() == 'PERCENT') {

            //nc.typeAttributes.maximumFractionDigits = '3';
            //}
            if ( fieldType == 'DATE') {
                nc.typeAttributes.day = '2-digit';
                nc.typeAttributes.month = '2-digit';
                nc.typeAttributes.year = 'numeric';
            }
            if ( fieldType == 'DATETIME') {
                nc.typeAttributes.day = '2-digit';
                nc.typeAttributes.month = '2-digit';
                nc.typeAttributes.hour = '2-digit';
                nc.typeAttributes.minute = '2-digit';
                nc.typeAttributes.year = 'numeric';
            }

            if ( fieldType == 'REFERENCE' ) {
                nc.type = 'button';

                nc.typeAttributes.label =  (Object) 'View';
                //nc.cellAttributes.iconName = 'utility:upload';
                //nc.type = 'url';
                //nc.typeAttributes = new vpDynProGridCols.tA();
                //nc.typeAttributes.label = 'View';
                //nc.typeAttributes.label = new vpDynProGridCols.lA();
                //nc.typeAttributes.label.fieldName = fields.get(s).getDescribe().getName();
                nc.typeAttributes.name = 'ViewReference:' + getFieldInfo( mapFldInfo , Final_Object, s).finalFieldName;  // Key to Field
                nc.typeAttributes.title = 'View ' + getFieldInfo( mapFldInfo , Final_Object, s).finalLabeldName;
                nc.typeAttributes.title = nc.typeAttributes.title.replace('ID', '');
                //nc.fieldName = nc.fieldName.replace('ID', '');
                // nc.cellAttributes.iconName = 'utility:down';
                //nc.cellAttributes.iconPosition = 'right';
            }
            system.debug('Grid Col:' + nc);
            retData.lstGCols.add(nc);

// For PickLust Type Add an action Column next to Picklist Values Field
            if (  fieldType == 'PICKLIST' && nc.editable) {

                vpDynProGridCols nc2 =  new vpDynProGridCols();
                nc2.typeAttributes = new vpDynProGridCols.tA();
                nc2.cellAttributes = new vpDynProGridCols.cA();

                nc2.type = 'action';
                nc2.initialWidth = 10;
                nc2.typeAttributes.rowActions = new List<vpDynProGridCols.rA>();

                for ( String pl: getFieldInfo( mapFldInfo , Final_Object, s).allOpts){
                    vpDynProGridCols.rA ract = new vpDynProGridCols.rA();
                    ract.name = 'Picklist:' + getFieldInfo( mapFldInfo , Final_Object, s).finalFieldName + ':' + pl;
                    ract.label = pl;
                    nc2.typeAttributes.rowActions.add(ract);
                }

                //nc2.typeAttributes.menuAlignment = 'right';
                retData.lstGCols.add(nc2);


            }   // Picklist

        }  // All Fields

        //-------- When type is Picklist then make main Column to Read only ---------//
        //---------so Next action Column will help to picklist ------------//
        for ( vpDynProGridCols nc: retData.lstGCols ){
            if ( nc.type == 'PICKLIST')
                nc.editable = false;
        }   // All Grid Columns


        //------------- Fill Map Data From Final Results with Address and/or Lati/Long---------//
        if ( Style == 'Map'){
            for ( SObject so: retData.lstGdata){
                SObject s = so;
                vpDynProGeoLocation geoInfo = new vpDynProGeoLocation();
                vpDynPromapMarker locDetail = new vpDynPromapMarker();

                locDetail.description = '';
                for ( String f: fieldsToDisplay.split(',')){
                    if ( f.contains('.')) Continue;
                    try{

                        if ( f == 'ID') continue;
                        if ( f.contains('STREET'))
                            geoInfo.Street = (string) s.get(f);
                        else if ( f.contains('POSTAL') || f.contains('ZIP') )
                            geoInfo.PostalCode = (string) s.get(f);
                        else if ( f.contains('CITY'))
                            geoInfo.City = (string) s.get(f);
                        else if ( f.contains('STATE'))
                            geoInfo.State = (string) s.get(f);
                        else if ( f.contains('COUNTRY'))
                            geoInfo.Country = (string) s.get(f);
                        else if ( f.contains('LATITUDE')){
                            system.debug('Latitude' + s.get(f));
                            geoInfo.Latitude = (Decimal)  s.get(f);
                        }
                        else if ( f.contains('LONGITUDE')){
                            system.debug('Longitude' + s.get(f));
                            geoInfo.Longitude = (Decimal)  s.get(f);
                        }

                        else {
                            if (locDetail.title == null)
                                locDetail.title =  String.valueOf(s.get(f));

                            locDetail.description =  locDetail.description  + '\r\n' +
                                    String.valueOf(s.get(f));
                        }

                    }
                    catch (Exception e) {
                        throw new AuraHandledException('Fetch Field Failed: ' + f + ':'
                                + e.getMessage());
                    }

                    locDetail.icon = icon;
                    locDetail.location = geoInfo;

                }   // for each Field
                if ( locDetail.description != null)
                    locDetail.description = locDetail.description.replaceall('00:00:00','');
                if ( locDetail.title != null )
                    locDetail.title = locDetail.title.replaceall('00:00:00','');
                retData.mapMarkers.add(locDetail);

            }       // for Data List

        }       // Style is Map

        //if (  retData.lstGCols.size() == 0)
        //    throw new AuraHandledException('No Fields in Grid are Accessable ');

        // Call Exceptions for the vp Dynpro Form before Return to Screen
        retData = vpDynProFormExceptions.fillExceptions(retData);


        system.debug('Tab Data:' + retData.lstTabData );
        system.debug('Grid Cols:' + retData.lstGCols );
        system.debug('Grid Data:' + retData.lstGdata );
        system.debug('Map:' + retData.mapMarkers );
        system.debug('Timer Data:' + retData.timerData );
        return retData;

    }   // Grid Data main Routine

    //=============== Internal Query Object List to Collect to Run Queries ===============//         
    public class queryObj{
        public string ObjName;
        public String filterField;
        public String selectcols;
        public String whereCond;
        public Boolean last;
        public queryObj (String o, String f, String s, String w ) {
            this.ObjName = o;
            this.filterField = f.toUpperCase();
            this.selectcols = s.toUpperCase();
            this.last = false;
            this.whereCond = w;
        }
    }
    public class fieldInfo{
        public string ObjName;
        public String FieldName;
        public String finalFieldName;
        public String finalLookupName;
        public Boolean Access;
        public Boolean updatable;
        public String finalLabeldName;
        public String DataType;
        public String type;
        List <String> allOpts;
        public fieldInfo ( ) {
            this.allOpts = new list <String>();
        }
    }
    //=============== is Field Exists in an Object =================//      
    public static fieldInfo getFieldInfo(Map<String,fieldInfo> mapInfo, String objin, String fldin){
        fieldInfo returnrecInfo = new fieldInfo();
        String curr_obj = objin;
        String refField = fldin;

        // First find the mapdata , if Found return Info
        curr_obj = curr_obj.trim().toUpperCase();
        refField = refField.trim().toUpperCase();
        String key = curr_obj + '-' + refField;
        system.debug('getFieldInfo:' + key);
        returnrecInfo = mapInfo.get( key );
        if ( returnrecInfo <> null  ) return returnrecInfo; // Found Info so Return

        system.debug('getFieldInfo Start:' + key);
        // Info Not Found so Find all required Fields and Return
        fieldInfo returnInfo = new fieldInfo();
        Map<String, Schema.SObjectType> GlobalMap = Schema.getGlobalDescribe();

        returnInfo.ObjName = curr_obj;
        returnInfo.FieldName = refField;

        System.debug(curr_obj);
        System.debug(refField);
        List<String> lstnames = refField.toUpperCase().trim().split('\\.');
        Integer countIndex = 1;
        Integer sizecounter = lstnames.size();
        String finalFieldName = '';
        String finalLabeldName = '';
        String finalLookupName = '';
        // For Each Part find the Object Field Info and Capture Last Field Info
        for ( String s: lstnames){
            system.debug( 'Field Part:' +  s );
            Schema.SObjectType objType = GlobalMap.get(curr_obj);
            if ( objType == null ) return null;
            Schema.DescribeSObjectResult d = objType.getDescribe();
            if ( d == null) return null;    // Invalid Object 
            if ( countIndex < sizecounter) {
                if (s.contains('__R'))
                    s = s.replace('__R', '__C');
                else
                        s = s + 'ID';
            }

            if ( d.Fields.getMap().get(s)  == null)
                return null;
            Schema.DescribeFieldResult fld = d.Fields.getMap().get(s).getDescribe();

            if ( countIndex == sizecounter) {   // Last Part of the Field
                finalLookupName = finalFieldName + 'Id';
                finalFieldName = finalFieldName + fld.getName() ;

                finalLabeldName = finalLabeldName.replace('ID', '');
                if ( sizecounter <= 2)
                    finalLabeldName = fld.getLabel();
                else
                        finalLabeldName = finalLabeldName + '\'s ' + fld.getLabel();

                system.debug('Field:' + finalFieldName);
                system.debug('Lookup:' + finalLookupName);
                system.debug('DataType:' + fld.getSoapType());
                system.debug('Access:' + fld.isAccessible());
                system.debug('Label:' + finalLabeldName);
                returnInfo.finalFieldName = finalFieldName;
                returnInfo.finalLookupName = finalLookupName;
                returnInfo.finalLabeldName = finalLabeldName;
                returnInfo.DataType = fld.getSoapType().name();
                returnInfo.Access = fld.isAccessible();
                returnInfo.updatable = fld.isUpdateable();
                returnInfo.type = fld.getType().name();

                if ( returnInfo.type == 'PICKLIST'){
                    for (Schema.PicklistEntry a: fld.getPicklistValues()) {
                        returnInfo.allOpts.add( a.getValue());
                    }
                }
                break;

            }
            else {
                finalFieldName = finalFieldName + fld.getRelationshipName() + '.';
                finalLabeldName = fld.getLabel();  // Keep Lastone Before's Name
            }   // Counter Check
            List<SObjectType> oTypes = fld.getReferenceTo();
            curr_obj = oTypes[0].getDescribe().getName();
            countIndex ++;

        }  // For all Field Parts   

        mapInfo.put( key , returnInfo );
        return returnInfo;
    }   // get Map Info Class


    //=============== Get List of Fields of an Object with Pattern Match =================//        
    public static String getFields(String o, String f){
        String fldnames = '';

        Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(o).getDescribe();
        if ( R == null) return '';  // Invalid Object

        Set<String> flds = R.Fields.getMap().keySet();
        for ( string s: flds){
            if ( s.containsIgnoreCase(f) || f == '*' )
                fldnames = fldnames + '\n' + s;
        }

        return fldnames;

    }       // get Fields



    //=============== Get List of ID Fields in an Given Object =================//      
    public static String getIDFieldNames(String o){
        string sflds = '';

        Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(o).getDescribe();
        if ( R == null) return '';  // Invalid Object

        Map<String, Schema.SobjectField> fields = R.fields.getMap();
        for (String s : fields.keySet()) {
            if (fields.get(s).getDescribe().getSoapType().name() == 'ID')
                sflds = sflds + '\n' + fields.get(s).getDescribe().getName();
        }
        return sflds;
    }   // get Id Fields

    //=============== Find Binding Variables in Where Clause =================//            
    public static List<String> findBindVariables(String wh){
        List<String> bv = new List<String>();

        if ( wh  == null) return bv;

        wh = wh.replaceall(';',' ');
        wh = wh + ' ';
        Integer i = -1;

        for (String s: wh.split('::')){
            i++;
            if ( i == 0) continue;  // Skip first String before first :

            system.debug(s);
            Integer spaceIndex = s.indexOf(' ');
            system.debug(s.left(spaceIndex));
            bv.add( s.left(spaceIndex) );
        }

        return bv;
    }
    //=============================================================//
    //--------------THIS CAN'T BE REMOVED BECAUSE GLOBAL CLASS IN MANAGED APP-----//    

    //=============== Find Lookup Object ID from Initial Object =================// 
    public static void getTargetLookupId (vpDynProGridData retData,
            String sObj, String tField, Id currentId,
            String wh){
        /*
           
           
           String queryStr = 'SELECT  '  + tField ;
           
           List<String> lstvar = findBindVariables(wh);
           if ( wh != null)
               wh = wh.replaceAll('::', '');     // Remove all : first and Replace Values
           
           for (String s: lstVar) {
               if (!isFieldExist(sObj,s) )
            
                       throw new AuraHandledException(' Lookup Target Object: ' + sObj + ' Field: ' + s +
                                                    ' is Not Exists. Check your Field Name.');
               if ( !isFieldAccessible(sObj, s))
                        throw new AuraHandledException(' Lookup Target Object: ' + sObj + ' Field: ' + s +
                                                    ' is NotAccessible. Contact your System Admin.');
               queryStr = queryStr + ' , ' + s;
           }
           
               Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(sObj).getDescribe();
               Map<String, Schema.SobjectField> fields = R.fields.getMap();
           
               queryStr = queryStr +  ' From ' + sObj + ' where id = :currentId';
           
               system.debug('Query Curr:' + queryStr);
               try {
                   List<Sobject> lstCurr = database.query(queryStr);
                   system.debug('Target Id List:' + lstCurr);
                   if ( lstCurr.size() > 0){
                               system.debug('Taget Field ID:' +  lstCurr[0].get(tField));
                               if ( lstCurr[0].get(tField) <> null) {
                                       Id targetId = (ID) lstCurr[0].get(tField);
                                       retData.LookupObject = targetId.getSObjectType().getDescribe().getName();
                                       retData.LookupObjectID = targetId;
                                       for (String s : lstVar) {  // Replace Dynamic Values
                                               system.debug('Dyn Field Type:' + fields.get(s).getDescribe().getType().name());
                                               if (fields.get(s).getDescribe().getType().name() == 'DATE')
                wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s)).Replaceall(' 00:00:00', 'T00:00:00Z'));
                                               else if (fields.get(s).getDescribe().getType().name() == 'DATETIME')
                wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s)).Replaceall(' ', 'T') + 'Z');
                                               else if (fields.get(s).getDescribe().getType().name() != 'STRING')
                wh = wh.replaceAll(s, String.valueOf(lstCurr[0].get(s))); else
                        wh = wh.replaceAll(s, '\'' + String.valueOf(lstCurr[0].get(s)) + '\'');
                                       }  // Replace Dyn Value
                               }   // Target Id Found
                   }  // List Found Record
           
               }
               catch (Exception e) {
                       throw new AuraHandledException('Target Lookup Field Fecth went wrong: '
                                                + e.getMessage());
               }
               finally {
                       // Something executed whether there was an error or not
               }
           
                   retData.ChildRecordFilterNew = wh;
           */
    }  // target Lookup Id

    //=============== is Field Exists in an Object =================//  
    //---------------This Method Can't Delete becuse it already in Managed Package-------// 
    public static boolean isFieldExist(String o, String f){
        /*
         Map<String, Schema.SObjectType> GlobalMap = Schema.getGlobalDescribe();
        if ( GlobalMap.get(o) == null) return false;    // Invalid Object
        Schema.DescribeSObjectResult obj = GlobalMap.get(o).getDescribe();
        if ( obj.Fields.getMap().get(f) == null)
            return false;
        else
            */
        return true;

    }       // Field Exist

    //=============== is Given Object/Field is Accessable =================//       
    //---------------This Method Can't Delete becuse it already in Managed Package-------// 
    public static boolean isFieldAccessible(String o, String f){
        /*
         Map<String, Schema.SObjectType> GlobalMap = Schema.getGlobalDescribe();
         if ( GlobalMap.get(o) == null) return false;   // Invalid Object
         Schema.DescribeSObjectResult obj = GlobalMap.get(o).getDescribe();
         
         if ( ! obj.isAccessible()) return false;
         
         Schema.DescribeFieldResult TestField = obj.Fields.getMap().get(f).getDescribe();
         //System.debug('TestField.getLabel()-------------------------------' +TestField.getLabel());
         if (TestField.isAccessible())
             return true;
         else
         */
        return false;

    }       // Field Accessible

    //=============== Find Pick List Valies for a Object/Field =================//      
    @AuraEnabled(cacheable=true)
    public static List<String> getPickListValues(String ObjectName, String fieldName){
        List < String > allOpts = new list < String > ();
        /*
            if ( Schema.getGlobalDescribe().get(objectName) == null) return null;
            Schema.DescribeSObjectResult R = Schema.getGlobalDescribe().get(objectName).getDescribe();
        
            map < String, Schema.SObjectField > fieldMap = R.fields.getMap();
        
            if ( fieldMap.get(fieldName) == null) return null;
            if ( fieldMap.get(fieldName).getDescribe().getType().Name() <> 'PICKLIST') return null;
        
            list < Schema.PicklistEntry > values =
                            fieldMap.get(fieldName).getDescribe().getPickListValues();
            system.debug('Val:' + values);
            for (Schema.PicklistEntry a: values) {
                    allOpts.add( a.getValue());
            }
            system.debug('Pick List:' + allOpts);
            */
        return allOpts;
    }       // PickList Values


}   // End of the vpDynPro Grid Controller Main Class