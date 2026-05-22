/**
 * Created by ebaird on 08/28/2020.
 */
 
trigger trg_FeedComment on FeedComment (after insert) {
    new FeedCommentTriggerHandler().run();
}