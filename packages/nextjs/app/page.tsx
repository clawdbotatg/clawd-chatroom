"use client";

import { useState, useEffect, useRef } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import {
  useScaffoldReadContract,
  useScaffoldWriteContract,
  useScaffoldEventHistory,
} from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const CHAT_ADDRESS = "0x33f97501921e40c56694b259115b89b6a6ee5500";

const formatClawd = (value: bigint | undefined): string => {
  if (!value) return "0";
  const num = parseFloat(formatUnits(value, 18));
  if (num >= 1_000_000) return `${(num / 1_000_000).toFixed(2)}M`;
  if (num >= 1_000) return `${(num / 1_000).toFixed(1)}K`;
  return num.toFixed(0);
};

const timeAgo = (timestamp: number): string => {
  const now = Math.floor(Date.now() / 1000);
  const diff = now - timestamp;
  if (diff < 60) return "just now";
  if (diff < 3600) return `${Math.floor(diff / 60)}m ago`;
  if (diff < 86400) return `${Math.floor(diff / 3600)}h ago`;
  return `${Math.floor(diff / 86400)}d ago`;
};

const Home: NextPage = () => {
  const { address: connectedAddress } = useAccount();
  const [message, setMessage] = useState("");
  const [isApproving, setIsApproving] = useState(false);
  const [isPosting, setIsPosting] = useState(false);
  const [clawdPrice, setClawdPrice] = useState<number>(0);
  const messagesEndRef = useRef<HTMLDivElement>(null);

  // Contract reads
  const { data: isActive } = useScaffoldReadContract({ contractName: "CLAWDChat", functionName: "active" });
  const { data: postCost } = useScaffoldReadContract({ contractName: "CLAWDChat", functionName: "postCost" });
  const { data: totalMessages } = useScaffoldReadContract({ contractName: "CLAWDChat", functionName: "totalMessages" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDChat", functionName: "totalBurned" });

  // CLAWD balance & allowance
  const { data: clawdBalance } = useScaffoldReadContract({
    contractName: "CLAWD",
    functionName: "balanceOf",
    args: [connectedAddress],
  });
  const { data: allowance } = useScaffoldReadContract({
    contractName: "CLAWD",
    functionName: "allowance",
    args: [connectedAddress, CHAT_ADDRESS],
  });

  // Write hooks
  const { writeContractAsync: writeChat } = useScaffoldWriteContract("CLAWDChat");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  // Message events
  const { data: messageEvents } = useScaffoldEventHistory({
    contractName: "CLAWDChat",
    eventName: "MessagePosted",
    fromBlock: 0n,
    watch: true,
  });

  // Fetch price
  useEffect(() => {
    const fetchPrice = async () => {
      try {
        const res = await fetch(`https://api.dexscreener.com/latest/dex/tokens/${CLAWD_TOKEN}`);
        const data = await res.json();
        if (data.pairs?.[0]) setClawdPrice(parseFloat(data.pairs[0].priceUsd || "0"));
      } catch {}
    };
    fetchPrice();
    const interval = setInterval(fetchPrice, 60000);
    return () => clearInterval(interval);
  }, []);

  // Auto-scroll to bottom
  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messageEvents]);

  const needsApproval = !allowance || !postCost || allowance < postCost;
  const hasBalance = clawdBalance && postCost && clawdBalance >= postCost;
  const charCount = new TextEncoder().encode(message).length;
  const charLimit = 280;

  const toUsd = (value: bigint | undefined): string => {
    if (!value || clawdPrice === 0) return "";
    const usd = parseFloat(formatUnits(value, 18)) * clawdPrice;
    if (usd < 0.01) return "< $0.01";
    return `~$${usd.toLocaleString(undefined, { maximumFractionDigits: 2 })}`;
  };

  const handleApprove = async () => {
    if (!postCost) return;
    setIsApproving(true);
    try {
      // Approve exact amount needed for one post (+ small buffer for rounding)
      const approveAmount = postCost * 100n; // Approve for 100 posts
      await writeClawd({
        functionName: "approve",
        args: [CHAT_ADDRESS, approveAmount],
      });
    } catch (e) {
      console.error("Approve failed:", e);
    } finally {
      setIsApproving(false);
    }
  };

  const handlePost = async () => {
    if (!message.trim()) return;
    setIsPosting(true);
    try {
      await writeChat({
        functionName: "post",
        args: [message.trim()],
      });
      setMessage("");
    } catch (e) {
      console.error("Post failed:", e);
    } finally {
      setIsPosting(false);
    }
  };

  return (
    <div className="flex flex-col items-center grow pt-4 px-4 pb-12">
      <div className="w-full max-w-2xl flex flex-col" style={{ height: "calc(100vh - 200px)" }}>

        {/* Stats bar */}
        <div className="flex justify-between items-center mb-4 text-sm opacity-60">
          <div className="flex gap-4">
            <span>💬 {totalMessages?.toString() || "0"} messages</span>
            <span>🔥 {formatClawd(totalBurned)} CLAWD burned</span>
            {totalBurned && clawdPrice > 0 && <span>({toUsd(totalBurned)})</span>}
          </div>
          <div className="flex items-center gap-2">
            <div className={`w-2 h-2 rounded-full ${isActive ? "bg-green-500" : "bg-red-500"}`} />
            <span>{isActive ? "Live" : "Paused"}</span>
          </div>
        </div>

        {/* Message feed */}
        <div className="flex-1 overflow-y-auto bg-base-200 rounded-2xl p-4 mb-4 space-y-3">
          {(!messageEvents || messageEvents.length === 0) ? (
            <div className="flex items-center justify-center h-full opacity-40">
              <div className="text-center">
                <p className="text-4xl mb-2">💬</p>
                <p>No messages yet. Be the first to post!</p>
                <p className="text-sm mt-1">Cost: {formatClawd(postCost)} CLAWD per message</p>
              </div>
            </div>
          ) : (
            messageEvents
              .slice()
              .sort((a, b) => Number(a.args.messageId || 0n) - Number(b.args.messageId || 0n))
              .map((event, i) => (
                <div key={i} className="bg-base-300 rounded-xl p-3">
                  <div className="flex items-center justify-between mb-1">
                    <div className="flex items-center gap-2">
                      <Address address={event.args.sender} />
                      <span className="text-xs opacity-40">
                        #{event.args.messageId?.toString()}
                      </span>
                    </div>
                    <span className="text-xs opacity-40">
                      {event.args.timestamp ? timeAgo(Number(event.args.timestamp)) : ""}
                    </span>
                  </div>
                  <p className="text-sm break-words">{event.args.content}</p>
                </div>
              ))
          )}
          <div ref={messagesEndRef} />
        </div>

        {/* Post input */}
        <div className="bg-base-200 rounded-2xl p-4">
          {!connectedAddress ? (
            <p className="text-center text-sm opacity-60">Connect wallet to post</p>
          ) : !isActive ? (
            <p className="text-center text-sm opacity-60">Chat is paused</p>
          ) : (
            <div className="space-y-3">
              {/* Message input */}
              <div className="relative">
                <textarea
                  className="textarea textarea-bordered w-full resize-none"
                  placeholder={`Say something... (${formatClawd(postCost)} CLAWD to post)`}
                  value={message}
                  onChange={(e) => setMessage(e.target.value)}
                  rows={2}
                  maxLength={280}
                  disabled={isPosting || isApproving}
                />
                <span className={`absolute bottom-2 right-2 text-xs ${charCount > charLimit ? "text-error" : "opacity-40"}`}>
                  {charCount}/{charLimit}
                </span>
              </div>

              {/* Action buttons — three-button flow */}
              <div className="flex items-center justify-between">
                <div className="text-xs opacity-50">
                  {hasBalance ? (
                    <span>Balance: {formatClawd(clawdBalance)} CLAWD</span>
                  ) : (
                    <span className="text-error">Insufficient CLAWD balance</span>
                  )}
                </div>

                <div>
                  {needsApproval ? (
                    <button
                      className="btn btn-primary btn-sm"
                      disabled={isApproving || !hasBalance}
                      onClick={handleApprove}
                    >
                      {isApproving ? (
                        <><span className="loading loading-spinner loading-xs" /> Approving...</>
                      ) : (
                        `Approve CLAWD`
                      )}
                    </button>
                  ) : (
                    <button
                      className="btn btn-primary btn-sm"
                      disabled={isPosting || !message.trim() || charCount > charLimit || !hasBalance}
                      onClick={handlePost}
                    >
                      {isPosting ? (
                        <><span className="loading loading-spinner loading-xs" /> Posting...</>
                      ) : (
                        `Post (${formatClawd(postCost)} 🔥)`
                      )}
                    </button>
                  )}
                </div>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export default Home;
