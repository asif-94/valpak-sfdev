({
	getcomponentData: function (component, event, helper, copytoClipboard) {

		if (component.get("v.Style") == 'Grid')
			helper.getrecordsData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == "Map")
			helper.getMapData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == "Tab")
			helper.getTabData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == "Stack")
			helper.getTabData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == "Accordion")
			helper.getTabData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == "Carousel")
			helper.getrecordsData(component, event, helper, copytoClipboard);
		if (component.get("v.Style") == 'Pdf')
			helper.getrecordsData(component, event, helper, copytoClipboard);



	},

	dispMethod: function (cmp, tabname) {
		var tempList = [];
		var pNo = cmp.get("v.pageNo");
		var vobjFromName;
		var vobjToName;
		var size = cmp.get("v.dispSize");
		if (tabname == "TabData-Table") {
			vobjFromName = "v.tabData"
			vobjToName = "v.dispList"
		}

		if (tabname == "MapData-Table") {
			vobjFromName = "v.mapMarkers"
			vobjToName = "v.dispmapMarkers"
		}
		if (tabname == "GridData-Table") {
			vobjFromName = "v.data"
			vobjToName = "v.dispdata"
		}

		console.log('vobjFromName:' + vobjFromName);
		console.log('vobjToName:' + vobjToName);
		tempList = cmp.get(vobjFromName);

		if (tempList) {

			// console.log("tempList:  "+ tempList);
			console.log("PageNumber:  " + pNo);
			console.log("std Helper:  RecordSize:  " + size + " ListSize " + tempList.length);
			if (size === 0)
				cmp.set(vobjToName, tempList);
			else
				cmp.set(vobjToName, tempList.slice((pNo - 1) * size, Math.min(pNo * size, tempList.length)));
			cmp.set("v.rowNumberOffset", (pNo - 1) * size);
			console.log(vobjToName + cmp.get(vobjToName));
		}

	},

	getrecordsData: function (component, event, helper, copytoClipboard) {
		var that = this;

		helper.showSpinner(component);
		/*
		var headerActions = [
			{
				label: 'To Clipboard',
				checked: false,
				name: 'toClipboard'
			},
		];

		 */
		var action = component.get("c.getGridData");
		console.log('Record Id:' + component.get("v.recordId"));
		console.log('paramrecordId:' + component.get("v.paramrecordId"));
		if ( component.get("v.recordId") === undefined){
			component.set("v.recordId", component.get("v.paramrecordId")) ;
		}

		/*
        console.log('Record Id-0:' + component.get("v.recordId")[0]);
        var rid  = component.get("v.recordId")[0];
        if ( rid == 0)
            rid = component.get("v.recordId");
        */
		action.setParams({
			recordId: component.get('v.recordId'),
			title: component.get("v.title"),
			icon: component.get("v.icon"),
			//sObjectName: component.get("v.sObjectName"),
			lookupField: component.get("v.lookupField"),
			ChildRelationshipName: component.get("v.ChildRelationshipName"),
			ChildRecordTitleField: component.get("v.ChildRecordTitleField"),
			ChildRecordFilter: component.get("v.ChildRecordFilter"),
			ChildRecordsOrderBy: component.get("v.ChildRecordsOrderBy"),
			fieldsToDisplay: component.get("v.fieldsToDisplay"),
			Style: component.get("v.Style"),
			mode: component.get("v.mode")


		});
		action.setCallback(this, function (response) {

			// Checking the server response state
			let state = response.getState();
			if (state === "SUCCESS") {

				// $roots keeps previous parent properties as they will be added as a prefix for each prop.
				// $sep is just a preference if you want to seperate nested paths other than dot.
				const flatten = (obj, roots = [], sep = '.') => Object
				// find props of given object
					.keys(obj)
					// return an object by iterating props
					.reduce((memo, prop) => Object.assign(
						// create a new object
						{},
						// include previously returned object
						memo,
						Object.prototype.toString.call(obj[prop]) === '[object Object]'
							// keep working if value is an object
							? flatten(obj[prop], roots.concat([prop]))
							// include current prop and value and prefix prop with the roots
							: {[roots.concat([prop]).join(sep)]: obj[prop]}
					), {})

				var gdata = response.getReturnValue().lstGdata;
				var gridlflatdata = gdata.map(function (row) {
					return flatten(row)
				})
				console.log(JSON.stringify(gridlflatdata));

				console.log("Grid Data + Cols: ", response.getReturnValue());
				component.set("v.retData", response.getReturnValue());
				//component.set("v.data", response.getReturnValue().lstGdata);
				component.set("v.data", gridlflatdata);
				component.set("v.columns", response.getReturnValue().lstGCols);

				component.set("v.listSize", response.getReturnValue().lstGdata.length);
				component.set('v.setup', response.getReturnValue().dynProSetup);
				component.set('v.subCompsSetup', response.getReturnValue().subCompsSetup);
				component.set('v.gridHeight', response.getReturnValue().dynProSetup.Grid_Height__c);
				console.log("V subCompsSetup: ", response.getReturnValue().subCompsSetup);
				if (copytoClipboard == true) {
					helper.copyToClipBoard(component.get('v.retData.lstGdata') );
				}

				// Set URL for PDF
				var vfpage = '/apex/vpDynproPdfVf';

				if (component.get("v.setup").Custom_PDF_VF_Page__c){
					vfpage = '/apex/' + component.get("v.setup").Custom_PDF_VF_Page__c;
				}


				var url = vfpage + '?id=' + component.get('v.recordId') +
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


				if (response.getReturnValue().dynProSetup.Records_Per_Page__c)
					component.set('v.dispSize', response.getReturnValue().dynProSetup.Records_Per_Page__c);
				helper.dispMethod(component, "GridData-Table");

				//var actions = [{ label: 'View Record', name: 'view' }];
				var actions = [];
				if (response.getReturnValue().dynProSetup.Hide_View_Button__c != true)
					actions.push({label: 'View Record', name: 'view'});

				if (component.get("v.mode") == 'edit')
					actions.push({label: 'Edit Record', name: 'edit'});
				actions.push({label: 'To Clipboard', name: 'toClipboard'});
				var cols = component.get('v.columns');
				cols.push({type: 'action', typeAttributes: {rowActions: actions}});
				/*  No Col 1 Header Acton Required any more
				//cols.push({ type: 'text', actions: headerActions  	});
				var modifiedArray = cols.map(function (e, index) {
					if (index === 0)
						return Object.assign(e, {type: 'text', actions: headerActions});
					else
						return e;
				});
                */

				component.set("v.columns", cols);

				console.log("Grid Cols: ", cols);

				// Setup Auto Refresh if Defined
				if (component.get("v.setup").Auto_Refresh__c > 0) {
					helper.DestroyTimer(component, event, helper);
					var myjsTimeOutVar = setTimeout((function () {
						that.getrecordsData(component, event, helper);
					}), component.get("v.setup").Auto_Refresh__c * 60000);
					component.set("v.jsTimeOutVar", myjsTimeOutVar);
				}

				helper.findPopupMessageFlag(component, event, helper);


			} else if (state === "ERROR") {
				let errors = response.getError();
				console.log(errors);
				component.set("v.error", errors);
				let message = 'Unknown error'; // Default error message
				// Retrieve the error message sent by the server
				if (errors && Array.isArray(errors) && errors.length > 0) {
					message = errors[0].message;
					component.set("v.error", message);
					// Display the Error in Toast
					//  var resultsToast = $A.get("e.force:showToast");
					//  resultsToast.setParams({message
					//                         });
					//  resultsToast.fire();
				}
				// Display the message
				console.error(message);

			} else {
				// Handle other reponse states
			}
			helper.hideSpinner(component);

		});
		$A.enqueueAction(action);


	},

	getTabData: function (component, event, helper, copytoClipboard) {
		var that = this;
		helper.showSpinner(component);
		// Now Call get Data method to Backend Server
		var fieldsstr = component.get("v.fieldsToDisplay");
		fieldsstr = fieldsstr.replace(/\s/g, '');
		var fields = fieldsstr.split(",");
		console.log("fields: ", fields);
		component.set("v.fieldsArray", fields);

		var action = component.get("c.getGridData");
		console.log('Record Id:' + component.get("v.recordId"));
		console.log('paramrecordId:' + component.get("v.paramrecordId"));
		if ( component.get("v.recordId") === undefined){
			component.set("v.recordId", component.get("v.paramrecordId")) ;
		}
		// console.log('Record Id-0:' + component.get("v.recordId")[0]);
		action.setParams({
			recordId: component.get('v.recordId'),
			title: component.get("v.title"),
			icon: component.get("v.icon"),
			//sObjectName: component.get("v.sObjectName"),
			lookupField: component.get("v.lookupField"),
			ChildRelationshipName: component.get("v.ChildRelationshipName"),
			ChildRecordTitleField: component.get("v.ChildRecordTitleField"),
			ChildRecordFilter: component.get("v.ChildRecordFilter"),
			ChildRecordsOrderBy: component.get("v.ChildRecordsOrderBy"),
			fieldsToDisplay: component.get("v.fieldsToDisplay"),
			Style: component.get("v.Style"),
			mode: component.get("v.mode")


		});
		action.setCallback(this, function (response) {

			// Checking the server response state
			let state = response.getState();
			if (state === "SUCCESS") {
				console.log("Tab Data: ", response.getReturnValue());
				component.set("v.retData", response.getReturnValue());
				var tabData = response.getReturnValue().lstTabData;

				console.log("V Data: ", tabData);
				component.set("v.tabData", tabData);
				component.set("v.listSize", tabData.length);
				component.set('v.setup', response.getReturnValue().dynProSetup);
				component.set('v.subCompsSetup', response.getReturnValue().subCompsSetup);
				console.log("V setup: ", response.getReturnValue().dynProSetup);
				console.log("V subCompsSetup: ", response.getReturnValue().subCompsSetup);
				component.set('v.gridHeight', response.getReturnValue().dynProSetup.Grid_Height__c);

				if (copytoClipboard) {
					helper.copyToClipBoard(component.get('v.retData.lstGdata') );
				}


				var vfpage = '/apex/ldrdPdfVf';

				if (component.get("v.setup").Custom_PDF_VF_Page__c){
					vfpage = '/apex/' + component.get("v.setup").Custom_PDF_VF_Page__c;
				}


				var url = vfpage + '?id=' + component.get('v.recordId') +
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

				if (response.getReturnValue().dynProSetup.Records_Per_Page__c)
					component.set('v.dispSize', response.getReturnValue().dynProSetup.Records_Per_Page__c);

				helper.dispMethod(component, "TabData-Table");

				// Setup Auto Refresh if defined
				if (component.get("v.setup").Auto_Refresh__c > 0) {

					helper.DestroyTimer(component, event, helper);
					var myjsTimeOutVar = setTimeout((function () {
						that.getTabData(component, event, helper);
					}), component.get("v.setup").Auto_Refresh__c * 60000);
					component.set("v.jsTimeOutVar", myjsTimeOutVar);
				}

				helper.findPopupMessageFlag(component, event, helper);

			} else if (state === "ERROR") {
				let errors = response.getError();
				console.log(errors);
				component.set("v.error", errors);
				let message = 'Unknown error'; // Default error message
				// Retrieve the error message sent by the server
				if (errors && Array.isArray(errors) && errors.length > 0) {
					message = errors[0].message;
					component.set("v.error", message);
				}
				// Display the message
				console.error(message);

			} else {
				// Handle other reponse states
			}

			helper.hideSpinner(component);

		});
		$A.enqueueAction(action);


	},

	getMapData: function (component, event, helper, copytoClipboard) {

		var that = this;
		helper.showSpinner(component);
		var action = component.get("c.getGridData");
		console.log('Record Id:' + component.get("v.recordId"));
		console.log('paramrecordId:' + component.get("v.paramrecordId"));
		if ( component.get("v.recordId") === undefined){
			component.set("v.recordId", component.get("v.paramrecordId")) ;
		}
		// console.log('Record Id-0:' + component.get("v.recordId")[0]);
		action.setParams({
			recordId: component.get('v.recordId'),
			title: component.get("v.title"),
			icon: component.get("v.icon"),
			//sObjectName: component.get("v.sObjectName"),
			lookupField: component.get("v.lookupField"),
			ChildRelationshipName: component.get("v.ChildRelationshipName"),
			ChildRecordTitleField: component.get("v.ChildRecordTitleField"),
			ChildRecordFilter: component.get("v.ChildRecordFilter"),
			ChildRecordsOrderBy: component.get("v.ChildRecordsOrderBy"),
			fieldsToDisplay: component.get("v.fieldsToDisplay"),
			Style: component.get("v.Style"),
			mode: component.get("v.mode")


		});
		action.setCallback(this, function (response) {

			// Checking the server response state
			let state = response.getState();
			if (state === "SUCCESS") {
				component.set("v.retData", response.getReturnValue());
				component.set('v.mapMarkers', response.getReturnValue().mapMarkers);
				component.set('v.setup', response.getReturnValue().dynProSetup);
				component.set('v.subCompsSetup', response.getReturnValue().subCompsSetup);
				component.set('v.zoomLevel', response.getReturnValue().dynProSetup.MapZoomLevel__c);
				component.set('v.markersTitle', component.get('v.title'));
				component.set('v.showFooter', true);
				console.log(response.getReturnValue().mapMarkers);
				component.set("v.listSize", component.get('v.mapMarkers').length);
				component.set('v.gridHeight', response.getReturnValue().dynProSetup.Grid_Height__c);
				console.log("V subCompsSetup: ", response.getReturnValue().subCompsSetup);
				if (copytoClipboard) {
					helper.copyToClipBoard(component.get('v.retData.lstGdata') );
				}

				// Set URL for PDF
				var vfpage = '/apex/ldrdPdfVf';

				if (component.get("v.setup").Custom_PDF_VF_Page__c){
					vfpage = '/apex/' + component.get("v.setup").Custom_PDF_VF_Page__c;
				}


				var url = vfpage + '?id=' + component.get('v.recordId') +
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

				if (response.getReturnValue().dynProSetup.Records_Per_Page__c)
					component.set('v.dispSize', response.getReturnValue().dynProSetup.Records_Per_Page__c);
				helper.dispMethod(component, "MapData-Table");

				// Setup Auto Refresh if Setup
				if (component.get("v.setup").Auto_Refresh__c > 0) {
					helper.DestroyTimer(component, event, helper);
					var myjsTimeOutVar = setTimeout((function () {
						that.getMapData(component, event, helper);
					}), component.get("v.setup").Auto_Refresh__c * 60000);
					component.set("v.jsTimeOutVar", myjsTimeOutVar);
				}
				helper.findPopupMessageFlag(component, event, helper);
			} else if (state === "ERROR") {
				let errors = response.getError();
				console.log(errors);
				component.set("v.error", errors);
				let message = 'Unknown error'; // Default error message
				// Retrieve the error message sent by the server
				if (errors && Array.isArray(errors) && errors.length > 0) {
					message = errors[0].message;
					component.set("v.error", message);
				}
				// Display the message
				console.error(message);

			} else {
				// Handle other reponse states
			}
			helper.hideSpinner(component);
		});
		$A.enqueueAction(action);

		// helper.hideSpinner(component);
	},
	sortData: function (cmp, fieldName, sortDirection) {
		//  helper.showSpinner(component);
		var data = cmp.get("v.data");
		console.log('Before Sort:' + data);
		var reverse = sortDirection !== 'asc';
		//sorts the rows based on the column header that's clicked
		data.sort(this.sortBy(fieldName, reverse))
		//  helper.hideSpinner(component);
		cmp.set("v.data", data);
		cmp.set("v.dispdata", data);
		cmp.set("v.pageNo", 1);
		cmp.set("v.rowNumberOffset", 0);
		if (cmp.get("v.dispSize") > 0) // Show Only First Page Data
			cmp.set("v.dispdata", data.slice(0, cmp.get("v.dispSize")));

		cmp.set("v.enableInfiniteLoading",true);
		cmp.set('v.loadMoreStatus', '');
		console.log('After Sort:' + data);

	},
	sortBy: function (field, reverse, primer) {
		var key = primer ?
			function (x) {
				return primer(x[field])
			} :
			function (x) {
				return x[field]
			};
		//checks if the two rows should switch places
		reverse = !reverse ? 1 : -1;
		return function (a, b) {
			return a = key(a), b = key(b), reverse * ((a > b) - (b > a));
		}
	},
	storeColumnWidths: function (widths) {
		//localStorage.setItem('datatable-in-action', JSON.stringify(widths));
	},
	resetLocalStorage: function () {
		// localStorage.setItem('datatable-in-action', null);
	},
	getColumnWidths: function () {
		var widths = localStorage.getItem('datatable-in-action');

		try {
			widths = JSON.parse(widths);
		} catch (e) {
			return [];
		}
		return Array.isArray(widths) ? widths : [];
	},
	saveDataTable: function (cmp, event, helper) {

		//var oldData =  cmp.get("v.dispdata");
		var oldData = cmp.get("v.data");

		//var oldDatamap = new Map(oldData.map(i => [i.Id, i]));
		//const oldDatamap = new Map(oldData.map(obj => [ obj.Id, obj ]));

		// Convert the Old Data List into Map First, so Can be Used Later
		const arrayToObject = (array) =>
			array.reduce((obj, item) => {
				obj[item.Id] = item
				return obj
			}, {})

		const oldDatamap = arrayToObject(oldData);

		var newDatamap = new Map();
		//const newDatamap = oldDatamap;
		console.log('Old Data' + JSON.stringify(oldData));
		console.log('Old Data Map' + JSON.stringify(oldDatamap));
		//var editedRecords =  cmp.find("gridDataTable").get("v.draftValues");


		// Read Draft Records from Event and Overlay the Old Record and Fill to Map
		var draftValues = event.getParam('draftValues');

		console.log('draftValues' + JSON.stringify(draftValues));

		draftValues.forEach(function (draftRecord) {
			console.log('draftRecord Id:' + draftRecord.Id);

			console.log('oldRecord Map:' + JSON.stringify(oldDatamap[draftRecord.Id]));
			var oldRecord = oldDatamap[draftRecord.Id];
			newDatamap.set(oldRecord.id, oldRecord);
			console.log('oldRecord' + oldRecord);
			console.log('draftRecord' + draftRecord);
			newDatamap[draftRecord.Id] = Object.assign(
				{},
				oldRecord,
				draftRecord
			);
		});
		console.log('newDatamap 1:' + JSON.stringify(newDatamap));
		// Read Local Draft Values and Process to New Map if Not Exists
		// This is required to Takecare Picklist Values Changed action buttons
		var localdraftValues = cmp.get("v.locdraftValues");
		console.log('localdraftValues:' + JSON.stringify(localdraftValues));
		localdraftValues.forEach(function (df) {
			var currid = df["Id"];
			console.log('loc df Id:' + currid );
			var newmaprecFound = newDatamap[currid];
			console.log('newmaprecFound:' + JSON.stringify(newmaprecFound));
			var oldRecord = oldDatamap[df["Id"]];
			if ( newmaprecFound == undefined){
				console.log('Loc oldRecord:' + oldRecord);
				newDatamap[df["Id"]] = Object.assign(
					{},
					oldRecord,
					oldRecord
				);
			}
		});

		console.log('newDatamap 2:' + JSON.stringify(newDatamap));
		// Call Apex Save Grid and Get Return Messages if any
		var action = cmp.get("c.savegridData");
		action.setParams({
			oldData: oldData,
			// oldDatamap: oldDatamap,
			updatedDatamap: newDatamap,
			// draftValues: draftValues,
			//sObjectName: cmp.get("v.sObjectName"),
			ChildRecordTitleField: cmp.get("v.ChildRecordTitleField"),
			fieldsToDisplay: cmp.get("v.fieldsToDisplay"),
			mdsetup: cmp.get("v.setup")
		});
		action.setCallback(this, function (response) {
			var state = response.getState();
			console.log('Update Response:' + state);
			// var griderrors1 = response.getReturnValue().errors;
			console.log("Error Return Response:" + JSON.stringify(response.getReturnValue()));
			if (state === "SUCCESS") {
				//if update Call Success
				var griderrors = response.getReturnValue().errors;
				if (griderrors.length === 0) {
					cmp.set("v.errors", "");

					cmp.set("v.draftValues",[]);
					cmp.set("v.locdraftValues",[]);
					cmp.set("v.gridcellsedited",false);

					helper.showToast({
						"title": "Success!!!",
						"type": "success",
						"message": cmp.get("v.title") + ": Your changes are saved."
					});
					helper.getrecordsData(cmp, event, helper);
				} else { //if update got failed
					var errors = {rows: {}, table: {}}
					var tableMessages = [];
					griderrors.forEach(
						error => errors.rows[error.Id] = {title: error.title, messages: [error.messages]}
					);

					griderrors.forEach(
						error => tableMessages = tableMessages.concat(error.messages)
					);
					errors.table.title = "We found error(s) in " + griderrors.length + " records(s)...";
					errors.table.messages = tableMessages;
					let unique = [...new Set(errors.table.messages)];
					console.log('unique:' + unique);
					errors.table.messages = unique;
					cmp.set("v.errors", errors);

					//cmp.set("v.errors", griderrors );
					helper.showToast({
						"title": "Error!!",
						"type": "error",
						"message": errors.table.title
					});
				}
			} else if (state === "ERROR") {
				let resperror = response.getError();

				console.log(resperror);


				let message = 'Unknown error'; // Default error message
				// Retrieve the error message sent by the server
				if (resperror && Array.isArray(resperror) && resperror.length > 0) {
					message = resperror[0].message;



				}
				helper.showToast({
					"title": "Error!",
					"type": "error",
					"message": cmp.get("v.title") + " Data Update Failed. " + message
				});
				// Display the message
				console.error(message);

			} else {
				// Handle other reponse states
			}

		});
		$A.enqueueAction(action);
	},

	showToast: function (params) {
		var toastEvent = $A.get("e.force:showToast");
		if (toastEvent) {
			toastEvent.setParams(params);
			toastEvent.fire();
		} else {
			alert(params.message);
		}
	},
	copyToClipBoard: function (vdata) {



		// $roots keeps previous parent properties as they will be added as a prefix for each prop.
		// $sep is just a preference if you want to seperate nested paths other than dot.
		const flatten = (obj, roots = [], sep = '.') => Object
		// find props of given object
			.keys(obj)
			// return an object by iterating props
			.reduce((memo, prop) => Object.assign(
				// create a new object
				{},
				// include previously returned object
				memo,
				Object.prototype.toString.call(obj[prop]) === '[object Object]'
					// keep working if value is an object
					? flatten(obj[prop], roots.concat([prop]))
					// include current prop and value and prefix prop with the roots
					: {[roots.concat([prop]).join(sep)]: obj[prop]}
			), {})


		var flatdata = vdata.map(function (row) {
			return flatten(row)
		})
		console.log('Copy to Clipboard flatdata: ' + JSON.stringify(flatdata));


		const el = document.createElement('textarea');
		var jsondata = flatdata;
		var fields = Object.keys(jsondata[0])
		var replacer = function (key, value) {
			return value === null ? '' : value
		}
		var csv = jsondata.map(function (row) {
			return fields.map(function (fieldName) {
				return JSON.stringify((row[fieldName]), replacer)
			}).join('\t')
		})
		//csv = csv.split('"').join('');

		csv.unshift(fields.join('\t')) // add header column
		csv = csv.join('\r\n');
		console.log(csv);
		el.value = csv;
		document.body.appendChild(el);
		el.select();
		document.execCommand('copy');
		document.body.removeChild(el);

	},
	findPopupMessageFlag: function (component, event, helper) {
        component.set("v.isShowPopupMessage", false);
        let showmessage = false;

        const flatten = (obj, roots = [], sep = '.') => Object
        // find props of given object
        .keys(obj)
        // return an object by iterating props
        .reduce((memo, prop) => Object.assign(
        // create a new object
        {},
        // include previously returned object
        memo,
        Object.prototype.toString.call(obj[prop]) === '[object Object]'
            // keep working if value is an object
            ? flatten(obj[prop], roots.concat([prop]))
            // include current prop and value and prefix prop with the roots
            : {[roots.concat([prop]).join(sep)]: obj[prop]}
        ), {})

        if (component.get("v.setup").Show_Popup_Message__c === "All The Time") {
            component.set("v.isShowPopupMessage", true);
            showmessage = true;
        }
        if (component.get("v.setup").Show_Popup_Message__c === "Only When Records Found" &&
            component.get("v.listSize") > 0 ) {
            component.set("v.isShowPopupMessage", true);
            showmessage = true;
        }
        if (component.get("v.setup").Show_Popup_Message__c === "Only When No Records" &&
            component.get("v.listSize") == 0 ) {
            component.set("v.isShowPopupMessage", true);
            showmessage = true;
        }
        console.log('Toast Type:' + component.get("v.setup.Alert_Toast_Type__c"));
        // Show Message in Toast , if Selected
        let popupParameters = []; 
        console.log('lstGdata:' + JSON.stringify( component.get("v.retData.lstGdata")) );
        console.log('data:' + JSON.stringify( component.get("v.data") ) );
        if ( JSON.stringify( component.get("v.retData.lstGdata")) != "[]") {
            let row1 = flatten(component.get("v.retData.lstGdata")[0]);

        Object.keys(row1).forEach(function(key){
            var value = row1[key];
            console.log(key + ':' + value);
            if (value[0] === '\/' )
                popupParameters.push({
                    url: value,
                    label: 'link',
                });
            else if ( key === 'Id' )
                popupParameters.push({
                    url: '/' + value,
                    label: 'record',
                });
            else if (key.includes(".Id") || key.endsWith("Id")	) // || key.endsWith("__c") )
                popupParameters.push({
                    url: '/' + value,
                    label: 'link',
                });
            else
                popupParameters.push(value);
        });
        }

        console.log('popupParameters:' + popupParameters);
        if ( showmessage == true &&
            component.get("v.setup.Alert_Toast_Type__c") != undefined){

        helper.showToast({
           // "title":  component.get("v.title")  + '(' +  component.get("v.listSize")  + ')' ,
            "type": component.get("v.setup.Alert_Toast_Type__c"),
            "mode" : component.get("v.setup.Alert_Toast_Mode__c"),
            "message": component.get("v.setup.Popup_Message_Text__c"),
            "messageTemplate" : component.get("v.setup.Popup_Message_Text__c"),
            "messageTemplateData" : popupParameters
        });
        component.set("v.isShowPopupMessage", false);
        }
        

    },
	DestroyTimer: function (component, event, helper) {
		console.log("component", component);
		console.log("event", event);
		console.log("helper", helper);
		var myjsTimeOutVar = component.get("v.jsTimeOutVar");
		console.log("myjsTimeOutVar", myjsTimeOutVar);
		if (myjsTimeOutVar)
			clearTimeout(myjsTimeOutVar);
	},
	showSpinner: function (component, event, helper) {
		var spinner = component.find('busyIndicator');
		$A.util.removeClass(spinner, 'slds-hide');

		//  var spinner = component.find("mySpinner");
		// component.set('v.isLoading',true);
		//$A.util.toggleClass(spinner, "slds-hide");
		// $A.util.removeClass(spinner, "slds-hide");
		//  var spinner = component.find('busyIndicator');
		//  $A.util.removeClass(spinner, 'slds-hide');
	},

	hideSpinner: function (component, event, helper) {
		var spinner = component.find('busyIndicator');
		$A.util.addClass(spinner, 'slds-hide');

		// var spinner = component.find("mySpinner");
		// $A.util.toggleClass(spinner, "slds-hide");
		//  $A.util.addClass(spinner, "slds-hide");
		// component.set('v.isLoading',false);
		//  var spinner = component.find('busyIndicator');
		//  $A.util.addClass(spinner, 'slds-hide');

	},
	// Generating Pdf  through VisualForce Page
	downloadPdfFile : function(component,event,helper){
		window.setTimeout(
			$A.getCallback(function() {
				// visualforce page URL
				window.location=component.get('v.url');
			}), 1000
		);
	},
    searchRecordsBySearchPhrase : function (component, helper) {
        
        let searchPhrase = component.get("v.searchPhrase");
        searchPhrase = searchPhrase.toLocaleLowerCase();
        console.log('Search:' + searchPhrase);
        if (!$A.util.isEmpty(searchPhrase)) {
            //let allData = component.get("v.retData.lstGdata");  //.get("v.data");
            let allData;
            if (component.get("v.Style") == 'Grid' ){
                allData = component.get("v.data");      // Full Flat Data
            }
            else {
                allData = component.get("v.retData.lstGdata");  // Full Grid Data
            } 

            let filteredData = allData.filter(record => JSON.stringify(Object.values(record)).toLocaleLowerCase().includes(searchPhrase));
            if (component.get("v.Style") != 'Grid' ){
            
            let filteredIds = [];
            filteredData.forEach(function(rec) {
                filteredIds.push(rec.Id);
            });
            console.log('filteredIds:' +  filteredIds);

            let alltabData = component.get("v.retData.lstTabData");
            console.log('alltabData:' + JSON.stringify(alltabData));
            let filteredtabData = alltabData.filter(record => filteredIds.includes(record.fid) );
            
            console.log('filteredtabData:' +  JSON.stringify(filteredtabData));
            
            component.set("v.tabData", filteredtabData);
            component.set("v.listSize", component.get("v.tabData").length);
            helper.dispMethod(component, "TabData-Table");

        }
        else {
            component.set("v.dispdata", filteredData);
           // component.set("v.data", filteredData);
            console.log('filteredData:' + filteredData);

            component.set("v.pageNo", 1);
            component.set("v.rowNumberOffset", 0);
            component.set("v.enableInfiniteLoading",false);
            component.set('v.loadMoreStatus', 'No more data to load');
            component.set("v.listSize", filteredData.length);
        
        }
        }
    },

})