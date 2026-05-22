({
    getrecordsData : function(component, event, helper) {

        var action = component.get("c.getGridData");

        action.setParams({
            recordId: component.get("v.recordId"),
            title: component.get("v.title"),
            icon: '',
            sObjectName: component.get("v.sObjectName"),
            lookupField: component.get("v.lookupField"),
            ChildRelationshipName: component.get("v.ChildRelationshipName"),
            ChildRecordTitleField: component.get("v.ChildRecordTitleField"),
            ChildRecordFilter: component.get("v.ChildRecordFilter"),
            ChildRecordsOrderBy : component.get("v.ChildRecordsOrderBy"),
            fieldsToDisplay : component.get("v.fieldsToDisplay"),
            Style : '',
            mode : ''


        });
        action.setCallback(this, function(response){

            // Checking the server response state
            let state = response.getState();
            if (state === "SUCCESS") {
                console.log("Response Return: ", response.getReturnValue());
                console.log("Timer Data ", response.getReturnValue().timerData);
                //component.set("v.data", response.getReturnValue().lstGdata);
                //component.set("v.columns", response.getReturnValue().lstGCols);
                component.set("v.timerData", response.getReturnValue().timerData);
                if ( response.getReturnValue().dynProSetup.Records_Per_Page__c)
                    component.set('v.dispSize', response.getReturnValue().dynProSetup.Records_Per_Page__c);
                helper.showTime(component, event, helper,component.get("v.timerData") );
            }
            else if (state === "ERROR") {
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

            }
            else {
                // Handle other reponse states
            }



        });
        $A.enqueueAction(action);


    },
    dispMethod : function(cmp) {
        var tempList = [];
        var pNo = cmp.get("v.pageNo");
        var size = cmp.get("v.dispSize");
        tempList = cmp.get("v.timerData");

        if (tempList){


            console.log("tempList:  "+ tempList);
            console.log("PageNumber:  "+ pNo);
            console.log("std Helper:  RecordSize:  "+ size+ " ListSize " + tempList.length);
            if ( size === 0)
                cmp.set("v.dispList",tempList);
            else
                cmp.set("v.dispList", tempList.slice((pNo-1)*size, Math.min(pNo*size, tempList.length)));
            console.log('dispList:' + cmp.get("v.dispList"));
        }

    },

    showTime : function(component,event, helper, timerData) {
        console.log("Show Time",timerData);
        var that = this;

        // Get todays date and time
        var now = new Date().getTime();
        var arrayLength = 0;
        if ( timerData ) arrayLength = timerData.length;
        for (var i = 0; i < arrayLength; i++) {
            var d = timerData[i];
            console.log("Time Record Index",i);
            console.log("Time Record Data",d);
            var countDownDate = d.myDateTime;
            console.log("Time", countDownDate );
            // var countDownDate = new Date("Jan 14, 2018 22:35:00").getTime();

            // Find the distance between now an the count down date
            var distance = countDownDate - now;
            // Reverse Counts when Select Show Count Up
            if ( countDownDate < now && component.get("v.showCounterUp")){
                //component.set("v.upwardMode",true);
                d.upwardMode = true;
                distance = now - countDownDate;
            }
            // If Both Hide when finish and Show Upward False then Seto 0
            if ( countDownDate < now &&
                !component.get("v.showCounterUp") &&
                !component.get("v.hidewhenFinish")){
                //component.set("v.upwardMode",true);
                d.upwardMode = true;
                distance = 0;
            }


            //component.set("v.distance",distance);
            d.distance = distance;
            if (distance <= 0 ) {
                //component.set("v.showCounter",  component.get("v.FinishMessage"));
                d.showCounter = component.get("v.FinishMessage");
                // return;
            }
            // Time calculations for days, hours, minutes and seconds
            var days = Math.floor(distance / (1000 * 60 * 60 * 24));
            var hours = Math.floor((distance % (1000 * 60 * 60 * 24)) / (1000 * 60 * 60));
            var minutes = Math.floor((distance % (1000 * 60 * 60)) / (1000 * 60));
            var seconds = Math.floor((distance % (1000 * 60)) / 1000);
            var DisplayFormat = component.get("v.DisplayFormat") ;
            if ( DisplayFormat ===  "Day" && days === 0){
                hours =  minutes = seconds = 0;
            }
            if ( DisplayFormat === "Hour" && hours === 0){
                minutes = seconds = 0;
            }
            if ( DisplayFormat === "Minute" && minutes === 0){
                seconds = 0;
            }

            //component.set("v.Days",  days);
            //component.set("v.Hours",  hours);
            //component.set("v.Minutes",  minutes);
            //component.set("v.Seconds",  seconds);
            d.Days = days;
            d.Hours = hours;
            d.Minutes = minutes;
            d.Seconds = seconds;
            // Output the result in an element with id="demo"
            var showstring = new String ();
            showstring =     days + "d " + hours + "h "
                + minutes + "m " + seconds + "s ";
            //component.set("v.showCounter",  showstring);
            d.showCounter = showstring;
            timerData[i] = d;
            console.log("Calc Time Data:", timerData[i])
        }
        console.log("End Time Data:", timerData)

        component.set("v.timerData", timerData);
        if ( timerData )
            component.set("v.listSize", timerData.length);

        that.dispMethod(component);
        setTimeout((function(){ that.showTime(component,event, helper,  component.get("v.timerData")); }), 1000);


    }
})