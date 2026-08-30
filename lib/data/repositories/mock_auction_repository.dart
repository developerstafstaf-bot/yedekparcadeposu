import '../models/auction_model.dart';
import '../models/bid_model.dart';

class MockAuctionRepository {
  static final List<AuctionModel> userCreatedAuctions = [];
  static final Map<String, List<BidModel>> customBidsStore = {};
  static final Map<String, List<Map<String, dynamic>>> directMessagesStore = {};
  static final Map<String, List<Map<String, dynamic>>> disputeMessagesStore = {};

  static final List<AuctionModel> sampleAuctions = [];
}
