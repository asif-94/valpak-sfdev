import { LightningElement } from "lwc";

/*Load the script to the component*/

import { loadScript } from "lightning/platformResourceLoader";

/*Read the excel uploaded data*/

import excelFileReader from "@salesforce/resourceUrl/ExcelReaderPlugin";

let XLS = {};

export default class ExcelFileReader extends LightningElement {

        /*Accepted formats for the excel file*/

    strAcceptedFormats = [".xls", ".xlsx"];

    strUploadFileName; //Store the name of the selected file.

    objExcelToJSON; //Javascript object to store the content of the file

    connectedCallback() {

        Promise.all([loadScript(this, excelFileReader)])

            .then(() => {

                XLS = XLSX;

            })

            .catch((error) => {

                console.log("An error occurred while processing the file");

            });

    }

    handleUploadFinished(event) {

        const strUploadedFile = event.detail.files;

        if (strUploadedFile.length && strUploadedFile != "") {

            this.strUploadFileName = strUploadedFile[0].name;
            console.log('strUploadFileName:' + this.strUploadFileName);
            
            this.readExcelFile(strUploadedFile[0])
                .then(excelFile => {
                    //console.log('TOTable' + helper.workbookToDataTable(excelFile.xlsx));
                    var tdata = this.workbookToDataTable(excelFile.xlsx);
                    console.log('tdata:' + tdata );

                    var eventdata = {status:"Success",  tableData:tdata};
                    // Creates the event
                    const selectedEvent = new CustomEvent('fileloaded', {
                            detail : eventdata
                    });
                    //dispatching the custom event
                    this.dispatchEvent(selectedEvent);

                })


        }

    }   // Upload Finish
    readExcelFile(file) {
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
    }   // Read Excel

    workbookToDataTable(exceldata) {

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
                //console.log('Cell Value:' + 'R:' + R + 'C:' + C + ':' + JSON.stringify(desired_cell) );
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
    


}