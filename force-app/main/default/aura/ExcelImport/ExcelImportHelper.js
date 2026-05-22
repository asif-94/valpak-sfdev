/**
 * Created by akantipu on 11/15/2019.
 */
({
    disableExcelInput: function(cmp) {
        cmp.set("v.disabled", true);
        cmp.set("v.isLoading", true);
    },

    enableExcelInput: function(cmp) {
        cmp.set("v.disabled", false);
        cmp.set("v.isLoading", false);
    },

    importTableAndThrowEvent: function(cmp, evt, helper) {
        evt.stopPropagation();
        evt.preventDefault();
        try {
            const file = helper.validateFile(cmp, evt);
            helper.readExcelFile(file)
                .then($A.getCallback(excelFile => {
                    //console.log('TOTable' + helper.workbookToDataTable(excelFile.xlsx));
                    var tdata = helper.workbookToDataTable(excelFile.xlsx);
                    helper.throwSuccessEvent(cmp, excelFile, tdata);
                }))
                .catch($A.getCallback(exceptionMessage => {
                    helper.throwExceptionEvent(cmp, exceptionMessage);

                }))
                .finally($A.getCallback(() => {
                    helper.enableExcelInput(cmp);
                }))
        } catch (exceptionMessage) {
            helper.throwExceptionEvent(cmp, exceptionMessage);
            helper.enableExcelInput(cmp);
        }
    },

    validateFile: function(cmp, evt) {
        const files = evt.getSource().get("v.files");
        if (!files || files.length === 0 || $A.util.isUndefinedOrNull(files[0])) {
            throw cmp.get("v.messageNoFileSpecified");
        }

        const file = files[0];
        const fileSizeThreshold = cmp.get("v.fileSizeThreshold");
        if (file.size > fileSizeThreshold) {
            throw (cmp.get("v.messageFileSizeExceeded") + ': ' + fileSizeThreshold + 'b');
        }
        return file;
    },

    readExcelFile: function(file) {
        return new Promise(function (resolve, reject) {
            const fileReader = new FileReader();
            fileReader.onload = event => {
                let filename = file.name;
                let binary = "";
                new Uint8Array(event.target.result).forEach(function (byte) {
                    binary += String.fromCharCode(byte);
                });

                try {
                    resolve({
                        "fileName": filename,
                        "xlsx": XLSX.read(binary, {type: 'binary', header: 1})
                    });
                } catch (error) {
                    reject(error);
                }
            };
            fileReader.readAsArrayBuffer(file);
        });
    },

    throwExceptionEvent: function(component, message) {
        const errorEvent = component.getEvent("onImport");
        errorEvent.setParams({
            "key": component.get("v.key"),
            "type": "ERROR",
            "message": message
        });
            component.set("v.status", "Error:" );
        component.set("v.statusmessage", message );    
        errorEvent.fire();
    },

    throwSuccessEvent: function(component, parsedFile, td) {

           
        const successEvent = component.getEvent("onImport");
        successEvent.setParams({
            "key": component.get("v.key"),
            "type": "SUCCESS",
            "fileName": parsedFile.fileName,
            "table": parsedFile.xlsx,
            "tabledata": td
        });
       // component.set("v.status", "Success:" );
        component.set("v.statusmessage", parsedFile.fileName + " Lines:" + td.length  );
         
        successEvent.fire();
    },
    workbookToDataTable: function(exceldata) {


        // console.log('myJSON:' +  JSON.stringify(exceldata) );

        var first_sheet_name = exceldata.SheetNames[0];

        console.log('first_sheet_name:' + first_sheet_name);

        var excelsheet = exceldata.Sheets[first_sheet_name];
        console.log('worksheet:' +  JSON.stringify(excelsheet) );
        console.log('Sheet Key:' +  excelsheet['!ref'] );


        var datatable = [[],[]];
        var range = XLSX.utils.decode_range(excelsheet['!ref']);
        var rows = 0;
        for(var R = range.s.r; R <= range.e.r; ++R) {
            rows++;
            datatable[R] = [];
            for(var C = range.s.c; C <= range.e.c; ++C) {
                var cell_address = {c:C, r:R};

                var cell_ref = XLSX.utils.encode_cell(cell_address);
                var desired_cell = excelsheet[cell_ref];
                console.log('Cell Value:' + 'R:' + R + 'C:' + C + ':' + JSON.stringify(desired_cell) );
                var desired_value = (desired_cell ? desired_cell.w : undefined);
                if ( desired_value == undefined)   // No Value
                    desired_value = (desired_cell ? desired_cell.v : undefined);
                //console.log('Cell Value:' + 'R:' + R + 'C:' + C + ':' + desired_value );
                datatable[R][C] = desired_value;
            }
        }
        console.log('Rows:' +  rows );
        return datatable;
    }
})