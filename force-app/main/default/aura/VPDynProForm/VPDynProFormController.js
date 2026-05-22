({

    doInit: function (component, event, helper) {


        component.set("v.currrecordId",  component.get("v.recordId"));

        component.set("v.newRecordObject",'Tes Output Value');
        // component.set('v.isLoading', true);

        // var spinner = component.find('busyIndicator');
        // $A.util.toggleClass(spinner, 'slds-hide');

        // helper.showSpinner(component);

        //  console.log("id: ", component.get("v.recordId"));
        // console.log("sObjectName: ", component.get("v.sObjectName"));
        console.log("Title: ", component.get("v.title"));
        /*
                var url = '/apex/vpDynPdfVf' + '?id=' + component.get('v.recordId') +
                    '&renderType=pdf' +
                    '&title=' +  component.get("v.title") +
                    '&icon=' + component.get("v.icon") +
                    '&lookupField=' + component.get("v.lookupField") +
                    '&ChildRelationshipName=' + component.get("v.ChildRelationshipName") +
                    '&ChildRecordTitleField=' + component.get("v.ChildRecordTitleField") +
                    '&ChildRecordFilter=' + component.get("v.ChildRecordFilter") +
                    '&ChildRecordsOrderBy=' + component.get("v.ChildRecordsOrderBy") +
                    '&fieldsToDisplay=' + component.get("v.fieldsToDisplay") +
                    '&mode=' + component.get("v.mode");
                    console.log("url: ",url);
                    component.set('v.url', url);
        */

        // Call Backend to Validate LigetTabDatacense Feature
        var action = component.get("c.checkValidLicense");
        action.setCallback(this, function (response) {
            console.log('License:' + response.getReturnValue());
            component.set("v.isLicenseValid", response.getReturnValue());
            if (component.get("v.isLicenseValid") == false) {
                component.set("v.licenceerror", "License Expired.  ");
                //return;
                component.set("v.fieldsToDisplay", "Id");
            }
            component.set("v.fieldsArray", component.get("v.fieldsToDisplay").split(','));

            helper.getcomponentData(component,event,helper);


            // component.set('v.isLoading', false);


            //  helper.hideSpinner(component);

        });
        $A.enqueueAction(action);

        // helper.hideSpinner(component);
    },

    loadMoreData: function (cmp, event, helper) {
        helper.showSpinner(cmp);
        console.log('data size:' + cmp.get("v.data").length);
        console.log('Disp size:' + cmp.get("v.dispdata").length);
        var size = cmp.get("v.dispSize");
        if ( cmp.get("v.dispdata").length >= cmp.get("v.data").length ){
            cmp.set("v.enableInfiniteLoading",false);
          //  cmp.set('v.loadMoreStatus', 'No more data to load');
        }
        else{
            var data = cmp.get("v.data");
            //console.log('Before slice:' + data);
            cmp.set("v.dispdata", data.slice(0, cmp.get("v.dispdata").length +  cmp.get("v.dispSize") ) );
        }

        helper.hideSpinner(cmp);
    },
    updateColumnSorting: function (cmp, event, helper) {
        helper.showSpinner(cmp);
        //cmp.set('v.isLoading', true);
        // We use the setTimeout method here to simulate the async
        // process of the sorting data, so that user will see the
        // spinner loading when the data is being sorted.
        setTimeout(function () {
            var fieldName = event.getParam('fieldName');
            var sortDirection = event.getParam('sortDirection');
            console.log('fieldName:' + fieldName);
            console.log('sortDirection:' + sortDirection);
            cmp.set("v.sortedBy", fieldName);
            cmp.set("v.sortedDirection", sortDirection);
            helper.sortData(cmp, fieldName, sortDirection);
            //cmp.set('v.isLoading', false);
            helper.hideSpinner(cmp);
        }, 0);
    },
    updateSelectedText: function (cmp, event) {
        var selectedRows = event.getParam('selectedRows');
        console.log('selectedRows' + JSON.stringify(selectedRows));
        cmp.set('v.selectedRows', selectedRows);
        cmp.set('v.selectedRowsCount', selectedRows.length);
    },
    storeColumnWidths: function (cmp, event, helper) {
        helper.storeColumnWidths(event.getParam('columnWidths'));
    },
    handleSaveEdition: function (component, event, helper) {
        //component.set('v.saveDraftValues', event.getParam('draftValues'));
        helper.saveDataTable(component, event, helper);

        //console.log('Draft Values' + JSON.stringify( component.get('v.saveDraftValues')));
    },
    handleCancel: function (component, event, helper) {
        component.set("v.locdraftValues",[]);
        component.set("v.draftValues",[]);
        component.set("v.gridcellsedited",false);
        helper.getrecordsData(component, event, helper);
    },
    handleRowAction: function (cmp, event, helper) {
        var action = event.getParam('action');
        var row = event.getParam('row');
        console.log('Action Name:' + action.name);
        switch (action.name) {
            case 'view':
                // console.log(JSON.stringify(row));
                //alert('view: ' + row["Id"]);
                /*
                var viewRecord = $A.get("e.force:navigateToSObject");
                viewRecord.setParams({
                    "recordId": row["Id"],
                    "target": "_blank"
                });
                viewRecord.fire();
                */
                var recordId = row["Id"];
                var url = '/'+ recordId;
                window.open(url, '_blank');
                break;
            case 'edit':

                var editRecordEvent = $A.get("e.force:editRecord");
                editRecordEvent.setParams({
                    "recordId": row["Id"],
                    "target": "_blank"
                });
                editRecordEvent.fire();


                break;
            case 'toClipboard':
                //var selectedRows = event.getParam('selectedRows');
                helper.copyToClipBoard([row]);
                console.log([row]);
                break;
            default:
                console.log([row]);
                // When Reference button Clicked Open in Current Tab
                if (action.name.includes('ViewReference')) {

                    var colN = action.name.replace('ViewReference:', '');
                    console.log(row[colN]);
                    /*
                    var viewRecord = $A.get("e.force:navigateToSObject");
                    viewRecord.setParams({
                        "recordId": row[colN],
                        "target": "_blank"
                    });
                    viewRecord.fire();
                        */
                    var recordId = row[colN];
                    var url = '/'+ recordId;
                    window.open(url, '_blank');

                }

                // For Picklist Action Find the Action Name and update the row data and Local Draft
                // Ex. Picklist:FieldName:PicklistValue
                if (action.name.includes('Picklist')) {
                    var str = action.name;
                    var res = str.split(":");

                    var df = cmp.get('v.locdraftValues');

                    var data = cmp.get('v.dispdata');
                    data = data.map(function(rowData) {
                        if (rowData["Id"] === row["Id"]) {
                            rowData[res[1]] = res[2];
                            df.push({Id: row["Id"]});
                        }
                        return rowData;
                    });
                    // Set the same Picklist Value to all Selected Rows
                    var selectedRows = cmp.get('v.selectedRows');
                    for (var i = 0; i < selectedRows.length; i++){
                        data = data.map(function(rowData) {
                            if (rowData["Id"] === selectedRows[i].Id) {
                                rowData[res[1]] = res[2];
                                df.push({Id: selectedRows[i].Id});
                            }
                            return rowData;
                        });
                    }
                    cmp.set("v.dispdata", data);




                    cmp.set("v.locdraftValues", df );

                    // Add this drfat Values, so Save Button Come when No Cells Edited
                    if ( cmp.get("v.gridcellsedited") == false)
                        cmp.set("v.draftValues", df );

                    // cmp.set("v.draftValues",  [{ Id: row["Id"]} ]);

                }


        }
    },
    handlecellchange: function (cmp, event, helper) {

        //var atomicChange = event.getParam('draftValues');
        var draftValues = event.getParam('draftValues');
        console.log('draftValues:' + JSON.stringify(draftValues));

        // Set this Value so to know Save button Opened
        cmp.set("v.gridcellsedited",true);


    },
    handleHeaderAction: function (cmp, event, helper) {
        // Retrieves the name of the selected filter
        var actionName = event.getParam('action').name;
        switch (actionName) {
            case 'toClipboard':
                var vdata = cmp.get("v.retData.lstGdata");
                console.log(vdata);
                helper.copyToClipBoard(vdata);

                break;
        }
    },

    newRecord: function (component, event, helper) {
        var createRecord = $A.get("e.force:createRecord");
        createRecord.setParams({
            "entityApiName": component.get("v.setup.New_Button_Object__c")
        });
        createRecord.fire();
    },
    viewRecord: function (component, event, helper) {
        /*
        var viewRecord = $A.get("e.force:navigateToSObject");
        viewRecord.setParams({
            "recordId": event.getSource().get("v.name")
        });
        viewRecord.fire();
        */
        var recordId = event.getSource().get("v.name");
        var url = '/'+ recordId;
        window.open(url, '_blank');
    },

    changePage: function (cmp, event, helper) {
        console.log('change Page');
        var tabname = event.getParam("tableName");
        console.log('tabname:' + tabname);
        if (tabname == "TabData-Table" ||
            tabname == "MapData-Table" ||
            tabname == "GridData-Table") {
            cmp.set("v.pageNo", event.getParam("pageNo"));
            cmp.set("v.dispSize", event.getParam("dispSize"));
            console.debug("current Page Number: " + cmp.get("v.pageNo"));
            helper.dispMethod(cmp, tabname);
        }

    },

    handleDestroy: function (component, event, helper) {

        console.log("handleDestroy");
        var val = event.getParam("value");
        console.log("Destroy Event Val", val);
        helper.DestroyTimer(component, event, helper);

    },

    handleLocationChange: function (component, event, helper) {

        console.log("location change:", component);

        var myjsTimeOutVar = component.get("v.jsTimeOutVar");
        console.log("myjsTimeOutVar", myjsTimeOutVar);
        if (myjsTimeOutVar)
            clearTimeout(myjsTimeOutVar);
        //    component.destroy();
        /*
        if (sforce.console.isInConsole()) {
            alert('in console');
        } else {
            alert('not in console');
            if ( myjsTimeOutVar)
                component.destroy();
        }

        */

    },
    showData: function (component, event, helper) {
        component.set('v.setup.Lazy_View__c', false);
    },

    hideData: function (component, event, helper) {
        component.set('v.setup.Lazy_View__c', true);
    },
    exportToClipboard: function (component, event, helper) {

        console.log('FormSaved:' + component.get('v.recordFormSaved'));

        if (component.get("v.Style") == 'Grid' ||
            component.get("v.Style") == 'Map' ){
            helper.copyToClipBoard(component.get('v.retData.lstGdata') );
        }
        else {
            if ( component.get('v.recordFormSaved') == true ){
                helper.getcomponentData(component,event,helper, true);
            }

            else {
                helper.copyToClipBoard(component.get('v.retData.lstGdata') );
            }

        }

        helper.hideSpinner(component);
    },
    handleSelectPdf: function (component, event, helper) {

        // This will contain the index (position) of the selected lightning:menuItem
        var selectedMenuItemValue = event.getParam("value");

        // Find all menu items
        var menuItems = component.find("menuItems");
        menuItems.forEach(function (menuItem) {
            // For each menu item, if it was checked, un-check it. This ensures that only one
            // menu item is checked at a time
            if (menuItem.get("v.checked")) {
                menuItem.set("v.checked", false);
            }
            // Check the selected menu item
            if (menuItem.get("v.value") === selectedMenuItemValue) {
                menuItem.set("v.checked", true);
            }
        });
        console.log('selectedMenuItemValue:' + selectedMenuItemValue);
        // Toggle PDF Show Flag
        if ( selectedMenuItemValue === 'showpdf')
            component.set('v.PdfFlag',true);
        if ( selectedMenuItemValue === 'hidepdf')
            component.set('v.PdfFlag',false);
        if ( selectedMenuItemValue === 'localfile')
            helper.downloadPdfFile(component,event,helper);

    },
    recordFormSuccess: function (component, event, helper) {
        component.set('v.recordFormSaved', true);
        console.log('recordFormSuccess:' + component.get('v.recordFormSaved'));
    },
    onChangeSearchPhrase : function (component, event, helper) {
        console.log('searchPhrase:' + component.get("v.searchPhrase"));
        if ($A.util.isEmpty(component.get("v.searchPhrase"))) {
            component.set("v.dispdata", component.get("v.data"));
           // component.set("v.dispdata", component.get("v.retData.lstGdata"));
            // component.set("v.data", component.get("v.retData.lstGdata"));
            component.set("v.enableInfiniteLoading",true);
            component.set('v.loadMoreStatus', '');
            component.set("v.listSize", component.get("v.dispdata").length);
        
            if (component.get("v.Style") != 'Grid' ){
                component.set("v.tabData",  component.get("v.retData.lstTabData"));
                component.set("v.listSize", component.get("v.tabData").length);
                helper.dispMethod(component, "TabData-Table");
            }
        }
        else {
            helper.showSpinner(component);
                helper.searchRecordsBySearchPhrase(component, helper);
            helper.hideSpinner(component);
        }
        
    },
    closeModel: function(component, event, helper) {
        // Set isShowPopupMessage attribute to false  
        component.set("v.isShowPopupMessage", false);
    },

});