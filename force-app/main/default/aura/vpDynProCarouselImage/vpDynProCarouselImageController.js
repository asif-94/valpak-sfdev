({
    doInit : function(component, event, helper) {
        var dataline = component.get('v.dataline');
        var fieldsArray = component.get('v.fieldsArray');
        // var outputText = component.find("outputTextId");

        // Find the Image Name, Name and Id for Data line and all Field as desc

        console.log('dataline:' + JSON.stringify(dataline));
        console.log('dataline:' + dataline);
        console.log('fieldsArray:' + component.get('v.fieldsArray'));
        console.log('imageName' + dataline[component.get('v.fieldsArray')[0]] );


        component.set("v.lineid",dataline['Id']);
        component.set("v.imageName",dataline[fieldsArray[0]] );
        component.set("v.header",dataline[fieldsArray[1]] );

        var description = '';
        description = dataline[fieldsArray[2]];

        for (var i = 3; i < fieldsArray.length; i++) {
            console.log('var:' + i);
            console.log(dataline[fieldsArray[i]]);
            if ( dataline[fieldsArray[i]])
                description+= ',' +  dataline[fieldsArray[i]];
        }

        component.set("v.description",description );
// outputText.set("v.value",dataline[FieldName]);
    }
})