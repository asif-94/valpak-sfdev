trigger tgr_BatchApexErrorEvent on BatchApexErrorEvent (after insert) {

    for(BatchApexErrorEvent evt:Trigger.new) {

        system.debug('BatchApexErrorEvent Raised' + Evt);
        Logger.Error(JSON.serialize(evt));

        }

        Logger.saveLog();
}