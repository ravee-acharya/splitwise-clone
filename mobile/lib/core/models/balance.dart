class MemberBalance {
  final String userId;
  final String? name;
  final double net;

  MemberBalance({required this.userId, this.name, required this.net});

  factory MemberBalance.fromJson(Map<String, dynamic> json) => MemberBalance(
        userId: json['userId'] as String,
        name: json['name'] as String?,
        net: (json['net'] as num).toDouble(),
      );
}

class SimplifiedPayment {
  final String fromUserId;
  final String toUserId;
  final double amount;

  SimplifiedPayment({required this.fromUserId, required this.toUserId, required this.amount});

  factory SimplifiedPayment.fromJson(Map<String, dynamic> json) => SimplifiedPayment(
        fromUserId: json['fromUserId'] as String,
        toUserId: json['toUserId'] as String,
        amount: (json['amount'] as num).toDouble(),
      );
}

class GroupBalances {
  final List<MemberBalance> balances;
  final List<SimplifiedPayment> simplifiedPayments;

  GroupBalances({required this.balances, required this.simplifiedPayments});

  factory GroupBalances.fromJson(Map<String, dynamic> json) => GroupBalances(
        balances: (json['balances'] as List<dynamic>? ?? [])
            .map((b) => MemberBalance.fromJson(b as Map<String, dynamic>))
            .toList(),
        simplifiedPayments: (json['simplifiedPayments'] as List<dynamic>? ?? [])
            .map((p) => SimplifiedPayment.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}
