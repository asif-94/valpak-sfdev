({
    getColumnDefinitions: function () {
        var columns = [
        { label: 'Name', fieldName: 'IdUrl', type: 'url',  typeAttributes: {label: { fieldName: 'Name' }, target: '_blank'}, sortable: "true",
            initialWidth: 80},
        {
            label: 'Mail Date',
            fieldName: 'mailDate',
            type: "date-local",
            typeAttributes:{
                month: "2-digit",
                day: "2-digit"
            },
            initialWidth: 120,
            sortable: true,
            cellAttributes: { alignment: 'left' }
        },
        {
            label: 'In-Home Date',
            fieldName: 'inhomeDt1',
            type: "date-local",
            typeAttributes:{
                month: "2-digit",
                day: "2-digit"
            },
            initialWidth: 140,
            sortable: true,
            cellAttributes: { alignment: 'left' },
        },
        { label: 'Mailing Qty', sortable: true, fieldName: 'jobQuantity', type: 'number' , initialWidth: 120},
        { label: 'Franchise', sortable: true, fieldName: 'FranchiseName', type: 'text',
             cellAttributes: { class: { fieldName: 'rowCssClass' }   } },
        {
            label: 'OnPage,Blue Order/Art Due',
            fieldName: 'opBlueOrdDueDatetime',
            type: 'date',
            typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' },
            sortable: true,
            cellAttributes: { alignment: 'left' }
        },
        {
            label: 'OnPage,Blue Art Approval',
            fieldName: 'opBlueArtFinalDatetime',
            type: 'date',
            typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' },
            sortable: true,
            cellAttributes: { alignment: 'left' }
        },
        {
            label: 'Off-Page,PlusOne Order/Art Due',
            fieldName: 'OffPlusOneOrdDueDatetime',
            type: 'date',
            typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' },
            sortable: true,
            cellAttributes: { alignment: 'left' }
        },
        {
            label: 'Off-Page,PlusOne Art Approval',
            fieldName: 'OffPlusOneFinalDatetime',
            type: 'date',
            typeAttributes: { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' },
            sortable: true,
            cellAttributes: { alignment: 'left' }
        }

        ];
        return columns;
    },

 getNTAColumnDefinitions: function () {           
    var NTAcolumns = [
        { label: 'Job NTA', fieldName: 'IdUrl', type: 'url',  typeAttributes: {label: { fieldName: 'Name' }, target: '_blank'}, sortable: "true"},
        {
            label: 'Mail Date',
            fieldName: 'MailDate',
            type: "date-local",
            typeAttributes:{
                month: "2-digit",
                day: "2-digit"
            },
            sortable: true,
            cellAttributes: { alignment: 'left' },
        },
        {
            label: 'In-Home Date',
            fieldName: 'InHomeDate',
            type: "date-local",
            typeAttributes:{
                month: "2-digit",
                day: "2-digit"
            },
            sortable: true,
            cellAttributes: { alignment: 'left' },
        },
        { label: 'Franchise', sortable: true, fieldName: 'FranchiseName', type: 'text' },
        { label: 'NTA Desc', sortable: true, fieldName: 'ZVP_NTA_Desc__c', type: 'text' },
        { label: 'Quantity', sortable: true, fieldName: 'ZVP_NTA_Qty__c', type: 'number' },
        { label: 'NTA Info', sortable: true, fieldName: 'ZVP_Job_NTA_Info_Display__c', type: 'text' },
        { label: 'Sub NTA', sortable: true, fieldName: 'ZVP_is_Sub_NTA__c', type: 'boolean' },
        ];

        return NTAcolumns;
    },

	getjobsData : function(component, event, helper) {
		var action = component.get("c.getMailingSchedule");
        component.set('v.data', null);
        component.set("v.isLoading", true);
        action.setParams({
            "objectId": component.get("v.recordId"),
            "marketFilter": component.get('v.marketFilter'),
            "ZipStFilter": component.get('v.ZipStFilter'),
            "mailFromFilter": component.get('v.mailFromFilter'),
            "mailToFilter": component.get('v.mailToFilter'),
            "brandFilter": component.get("v.brandFilter")
        });
        action.setCallback(this, function(response) {
            var data = response.getReturnValue();
            if (data != null){
                data.forEach(function(item) {
                    item['IdUrl'] = '/' + item['Id'];
                });
                data.forEach(row => {
                     
                        row.rowCssClass = (row.isClipper === false) ? 'blue-text' : 'red-text';
                    
                });

            }
            component.set("v.isLoading", false);  
            console.log(data); 
            
            component.set('v.data', data);   
                    
        });
        $A.enqueueAction(action);
	},
    
	getjobNTAsData : function(component, event, helper) {
		var action = component.get("c.getMailingScheduleNTAs");
        component.set('v.data', null);
        component.set("v.isLoading", true);
        action.setParams({
            "objectId": component.get("v.recordId"),
            "marketFilter": component.get('v.marketFilter'),
            "ZipStFilter": component.get('v.ZipStFilter'),
            "mailFromFilter": component.get('v.mailFromFilter'),
            "mailToFilter": component.get('v.mailToFilter'),
            "brandFilter": component.get("v.brandFilter")
        });
        action.setCallback(this, function(response) {
            var data = response.getReturnValue();
            if (data != null){
                data.forEach(function(item) {
                    item['IdUrl'] = '/' + item['Id'];
                });
                
                data.forEach(row => {
                    if (row.ZVP_Job__r) {
                        row.MailDate = row.ZVP_Job__r.ZVP_MailDate__c;
                        row.InHomeDate = row.ZVP_Job__r.ZVP_InhomeDt1__c;
                        row.FranchiseName = row.ZVP_Job__r.ZVP_Job_Franchise_Display_Name__c;
                    }
                });


            }
            component.set("v.isLoading", false);
            console.log(data); 
            component.set('v.data', data);
            
        });
        $A.enqueueAction(action);
	},
    sortBy: function(field, reverse, primer) {
        var key = primer
            ? function(x) {
                return primer(x[field]);
                }
            : function(x) {
                return x[field];
            };

        return function(a, b) {
            a = key(a);
            b = key(b);
            return reverse * ((a > b) - (b > a));
        };
    },
    handleSort: function(component, event, helper) {
        var sortedBy = event.getParam('fieldName');
        var sortDirection = event.getParam('sortDirection');

        var cloneData = component.get('v.data');
        cloneData.sort((this.sortBy(sortedBy, sortDirection === 'asc' ? 1 : -1)));
        
        component.set('v.data', cloneData);
        component.set('v.sortDirection', sortDirection);
        component.set('v.sortedBy', sortedBy);
    },
    handleCopy: function(component, event, helper) {
          var rows = component.get("v.data") || [];
        var columns = component.get("v.columns") || [];
        if (component.get("v.includeNTAs") == true){
            columns = component.get("v.NTAcolumns") || [];
        }

        if (!rows.length || !columns.length) {
            console.log('No data or columns to copy');
            return;
        }

        // Build header row
        var output = columns
            .map(function(col) { return col.label || ''; })
            .join('\t') + '\n';

        // Build each data row
        rows.forEach(function(row) {
            var line = columns.map(function(col) {
                var field = col.fieldName;
                var value = row[field];

                // Handle URL columns: copy label instead of URL
                if (col.type === 'url' && col.typeAttributes && col.typeAttributes.label && col.typeAttributes.label.fieldName) {
                    var labelField = col.typeAttributes.label.fieldName;
                    value = row[labelField];
                }

                // Clean tabs/newlines, handle null/undefined
                return (value !== undefined && value !== null) ? String(value).replace(/\t|\n/g, ' ') : '';
            }).join('\t');

            output += line + '\n';
        });

        // Copy to clipboard
        var textarea = document.createElement('textarea');
        textarea.value = output;
        textarea.style.position = 'fixed';
        textarea.style.opacity = '0';
        document.body.appendChild(textarea);
        textarea.select();
        document.execCommand('copy');
        document.body.removeChild(textarea);

        console.log('Datatable copied to clipboard');

    }
})